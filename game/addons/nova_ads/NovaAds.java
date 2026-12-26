package novashift;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;

import androidx.annotation.NonNull;

import com.google.android.libraries.ads.mobile.sdk.MobileAds;
import com.google.android.libraries.ads.mobile.sdk.common.AdLoadCallback;
import com.google.android.libraries.ads.mobile.sdk.common.AdRequest;
import com.google.android.libraries.ads.mobile.sdk.common.AgeRestrictedTreatment;
import com.google.android.libraries.ads.mobile.sdk.common.FullScreenContentError;
import com.google.android.libraries.ads.mobile.sdk.common.LoadAdError;
import com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration;
import com.google.android.libraries.ads.mobile.sdk.initialization.InitializationConfig;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAd;
import com.google.android.libraries.ads.mobile.sdk.rewarded.RewardedAdEventCallback;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;
import java.util.Set;

/**
 * One ad at a time, and only when the player asked for it. It goes: may we ask for ads here, then
 * start Google's kit, then load an ad, then show it. Every ask ends with exactly one "ended".
 * Google calls back on threads of its own, so everything here is done on the main one.
 */
public class NovaAds extends GodotPlugin {
	private static final String TAG = "NovaAds";
	/** Longer than this nobody waits for an ad. */
	private static final long PATIENCE = 20_000;
	/** Google's ads go stale after an hour. */
	private static final long FRESH = 55 * 60_000;

	private final Handler main = new Handler(Looper.getMainLooper());
	private final Runnable tooLong = () -> end("none");

	private String app = "";
	private String unit = "";
	private boolean children = true;

	private boolean asking;
	private boolean asked;
	private boolean starting;
	private boolean started;
	private boolean loading;
	/** The player is waiting for an ad right now. */
	private boolean wanted;
	private RewardedAd ad;
	private long loadedAt;
	private volatile boolean earned;

	public NovaAds(Godot godot) {
		super(godot);
	}

	@NonNull
	@Override
	public String getPluginName() {
		return "NovaAds";
	}

	@NonNull
	@Override
	public Set<SignalInfo> getPluginSignals() {
		return Collections.singleton(new SignalInfo("ended", String.class));
	}

	@UsedByGodot
	public void setUp(String app, String unit, boolean children) {
		this.app = app;
		this.unit = unit;
		this.children = children;
	}

	/** An ad may be wanted soon. Shows nothing. */
	@UsedByGodot
	public void prepare() {
		main.post(this::ask);
	}

	@UsedByGodot
	public void watch() {
		main.post(() -> {
			wanted = true;
			beginWait();
			ask();
		});
	}

	@UsedByGodot
	public void stop() {
		main.post(() -> {
			wanted = false;
			main.removeCallbacks(tooLong);
		});
	}

	@UsedByGodot
	public boolean hasChoices() {
		Activity activity = getActivity();
		return activity != null && UserMessagingPlatform.getConsentInformation(activity).getPrivacyOptionsRequirementStatus()
				== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
	}

	@UsedByGodot
	public void choices() {
		main.post(() -> {
			Activity activity = getActivity();
			if (activity != null) {
				UserMessagingPlatform.showPrivacyOptionsForm(activity, error -> {});
			}
		});
	}

	private void beginWait() {
		main.removeCallbacks(tooLong);
		main.postDelayed(tooLong, PATIENCE);
	}

	/** No ad this time, if anyone is waiting for one. */
	private void none() {
		if (wanted) {
			end("none");
		}
	}

	private void end(String why) {
		main.removeCallbacks(tooLong);
		wanted = false;
		emitSignal("ended", why);
	}

	/** Google wants to be asked once in every run of the app whether this player has to agree first. */
	private void ask() {
		Activity activity = getActivity();
		if (activity == null) {
			none();
			return;
		}
		if (asked) {
			agree(activity);
			return;
		}
		if (asking) {
			return;
		}
		asking = true;
		UserMessagingPlatform.getConsentInformation(activity).requestConsentInfoUpdate(activity,
				new ConsentRequestParameters.Builder().setTagForUnderAgeOfConsent(children).build(),
				() -> main.post(() -> {
					asking = false;
					asked = true;
					agree(activity);
				}),
				error -> main.post(() -> {
					Log.w(TAG, "No word on consent: " + error.getMessage());
					asking = false;
					// What he said last time still holds.
					start(activity);
				}));
	}

	/** Google's own question, where the law wants one. It only comes up when he asked for an ad. */
	private void agree(Activity activity) {
		if (!wanted) {
			start(activity);
			return;
		}
		main.removeCallbacks(tooLong);
		UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity, error -> main.post(() -> {
			if (wanted) {
				beginWait();
			}
			start(activity);
		}));
	}

	private void start(Activity activity) {
		if (!UserMessagingPlatform.getConsentInformation(activity).canRequestAds()) {
			none();
			return;
		}
		if (started) {
			load(activity);
			return;
		}
		if (starting) {
			return;
		}
		starting = true;
		RequestConfiguration.Builder players = new RequestConfiguration.Builder()
				.setMaxAdContentRating(RequestConfiguration.MaxAdContentRating.MAX_AD_CONTENT_RATING_G);
		if (children) {
			players.setAgeRestrictedTreatment(AgeRestrictedTreatment.CHILD);
		}
		InitializationConfig config = new InitializationConfig.Builder(app).setRequestConfiguration(players.build()).build();
		new Thread(() -> {
			MobileAds.initialize(activity.getApplicationContext(), config, status -> {});
			main.post(() -> {
				starting = false;
				started = true;
				load(activity);
			});
		}).start();
	}

	private void load(Activity activity) {
		if (ad != null && SystemClock.elapsedRealtime() - loadedAt < FRESH) {
			if (wanted) {
				show(activity);
			}
			return;
		}
		if (loading) {
			return;
		}
		loading = true;
		RewardedAd.load(new AdRequest.Builder(unit).build(), new AdLoadCallback<RewardedAd>() {
			@Override
			public void onAdLoaded(@NonNull RewardedAd loaded) {
				main.post(() -> {
					loading = false;
					ad = loaded;
					loadedAt = SystemClock.elapsedRealtime();
					Log.i(TAG, "An ad is ready");
					if (wanted) {
						show(activity);
					}
				});
			}

			@Override
			public void onAdFailedToLoad(@NonNull LoadAdError error) {
				main.post(() -> {
					loading = false;
					Log.w(TAG, "No ad: " + error.getMessage());
					none();
				});
			}
		});
	}

	private void show(Activity activity) {
		RewardedAd now = ad;
		ad = null;
		wanted = false;
		earned = false;
		main.removeCallbacks(tooLong);
		now.setAdEventCallback(new RewardedAdEventCallback() {
			@Override
			public void onAdShowedFullScreenContent() {
				Log.i(TAG, "The ad is up");
			}

			@Override
			public void onAdDismissedFullScreenContent() {
				main.post(() -> end(earned ? "earned" : "closed"));
			}

			@Override
			public void onAdFailedToShowFullScreenContent(@NonNull FullScreenContentError error) {
				Log.w(TAG, "The ad didn't show: " + error.getMessage());
				main.post(() -> end("none"));
			}
		});
		now.show(activity, reward -> earned = true);
	}
}
