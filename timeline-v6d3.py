"""Optional offline reader. python3 timeline-v6d3.py FILE.log > events.csv"""
import csv,sys,re,math,struct
out=csv.writer(sys.stdout)
out.writerow(['start','ms','seq','lost','event','value','detail'])
for line in open(sys.argv[1],errors='replace'):
 m=re.match(r'V6\w+ start=(\d+) ms=(\d+) part=\d+ seq=(\d+) lost=(\d+) (.*)',line)
 if not m:continue
 *key,msg=m.groups()
 def emit(name,x='',detail=''):out.writerow(key+[name,x,detail])
 if msg.startswith('D3 NMEA '):
  f=msg[8:].split('*')[0].split(',')
  t=f[0][-3:]
  if t=='RMC' and len(f)>8 and f[2]=='A':emit('course_candidate',f[8],t)
  elif t=='VTG' and len(f)>1:emit('course_candidate',f[1],t)
  elif t in ('HDT','THS') and len(f)>1:emit('heading_candidate',f[1],t)
  else:emit('sentence',f[0])
 elif msg.startswith('D3 '):emit(msg.split()[1],'',msg)
 elif msg.startswith('RG 0x520') or msg.startswith('lanes '):emit('phone','',msg)
 else:
  a=re.search(r'HUD seen .*?fkt (\w+) op d len (\d+): ([0-9a-f ]+)',msg)
  if not a:continue
  try:d=bytes.fromhex(a[3])
  except ValueError:continue
  if len(d)!=int(a[2]) or len(d)<2:continue
  h=int.from_bytes(d[:2],'big')
  if a[1]=='227' and h==19 and len(d)==7:emit('bar',d[5])
  if a[1] in ('204','20e','210'):emit(a[1],h,d[2:].hex())
  if a[1]=='21d' and h in (10,11):emit('lane_shape',h,d[2:].hex())
  if a[1]=='21d' and h in (4,5,6,7) and len(d)==34 and d[2:6]==bytes([0,0,3,7]):
   pts=list(struct.iter_unpack('>HH',d[6:]))
   x,y=pts[3];u,v=pts[0];w,z=pts[-1]
   dx=x-(u+w)/2;dy=(v+z)/2-y
   if 70<=math.hypot(dx,dy)<=83 and abs(math.hypot(u-w,v-z)-24)<3:
    emit('outline_tilt_candidate_deg',round(math.degrees(math.atan2(dx,dy)),1),str(pts))
