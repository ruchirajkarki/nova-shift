"""What shines back in wet and metal things: the canyon seen all the way round, small."""
s=open(__file__.replace('around.py','canyon.py')).read()
s=s.replace("cam.lens_unit='FOV'","cam.type='PANO';cam.panorama_type='EQUIRECTANGULAR'").replace("cam.angle=2*math.atan(28/88.);","")
s=s.replace("co.location=(0,7,72)","co.location=(5,6,-14)").replace("sc.render.resolution_x=sc.render.resolution_y=RES","sc.render.resolution_x=RES;sc.render.resolution_y=RES//2")
exec(s)
