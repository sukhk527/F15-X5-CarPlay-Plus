"""Offline polygon inventory. Run with Python 3 and a combined capture path."""
import sys,re,csv,struct,collections
rows=[]
pattern=r'HUD (out|in|seen|echo)\s+(?:(\w+>\w+) )?fkt 21d op (\w+) len (\d+):([ a-f0-9]*)'
for i,line in enumerate(open(sys.argv[1],errors='replace'),1):
    m=re.search(pattern,line)
    if not m: continue
    kind,addr,op,size,h=m.groups()
    try: d=bytes.fromhex(h)
    except ValueError: continue
    if len(d)<6: continue
    fields=dict(re.findall(r'(start|ms|seq)=(\d+)',line))
    t=int(fields.get('ms',-1))
    key=(fields.get('start',''),d)
    rows.append((i,t,key,kind,addr,op,int(size)))
idx=collections.defaultdict(list)
for i,t,key,k,*_ in rows:
    if k in ('in','out') and t>=0: idx[key].append(t)
w=csv.writer(sys.stdout)
w.writerow('line start ms direction address op classification buffer shape complete coordinates'.split())
for i,t,key,k,a,op,size in rows:
    start,d=key
    ok=len(d)==size==6+4*d[5]
    label={'out':'plugin','in':'reply','echo':'echo','seen':'unattributed'}[k]
    if k=='seen' and ok and t>=0:
        label='possible duplicate' if any(abs(t-x)<=500 for x in idx[key]) else 'external candidate'
    xy=' '.join('%d,%d'%p for p in struct.iter_unpack('>HH',d[6:])) if ok else ''
    w.writerow([i,start,t,k,a,op,label,*struct.unpack('>HH',d[:4]),ok,xy])
