// Relative change in valid GPS course, never a predicted route bearing.
// One writer (outgoing location stream). A single atomic snapshot for the HUD.
static u32 eStamp;
static int eDec(const u8 *v,u32 n) {
  if(!n||n>10)return -1;
  int a=0,frac=0,point=0;
  for(u32 i=0;i<n;i++){
    if(v[i]=='.'&&!point&&i&&i+1<n){point=1;continue;}
    if(v[i]<'0'||v[i]>'9')return -1;
    if(!point){a=a*10+v[i]-'0';if(a>359)return -1;}
    else if(point++==1)frac=v[i]-'0';
  }
  return a*10+frac;
}
static void eRmc(const u8 *v,u32 n,u32 now){
  static u32 last;
  static int course,prior;
  int speed=-1,c=-1,ok=0;
  for(u32 j=0,start=0,f=0;j<=n;j++){
    if(j<n && v[j]!=',')continue;
    if(f==2)ok=(j==start+1 && v[start]=='A');
    if(f==7)speed=eDec(v+start,j-start);
    if(f==8)c=eDec(v+start,j-start);
    if(f==12 && j>start && v[start]=='N')ok=0;
    f++;start=j+1;
  }
  int tilt=0;
  if(!ok||speed<60||speed>1600||c<0){last=0;prior=0;}
  else {
    int delta=course-c;
    if(delta>1800)delta-=3600;
    if(delta< -1800)delta+=3600;
    if(!last || now-last<500 || now-last>1600 || delta>350 || delta< -350)delta=prior=0;
    int total=delta;
    if(delta*prior>0)total+=prior;
    if(total>=90)tilt=total>=225?30:15;
    if(total<=-90)tilt=total<=-225?-30:-15;
    last=now;course=c;prior=delta;
  }
  __atomic_store_n(&eStamp,(now&~7u)|(u32)(tilt/15+3),__ATOMIC_RELEASE);
}
int eReadTilt(u32 now){
  u32 snap=__atomic_load_n(&eStamp,__ATOMIC_ACQUIRE);
  return snap && now-(snap&~7u)<1700 ? ((int)(snap&7)-3)*15 : 0;
}
