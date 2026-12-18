from test_hud_init import HARNESS, ROOT
import pathlib,subprocess,tempfile
code=HARNESS.split('int main()')[0]+r'''
#include <cassert>
#include <initializer_list>
int main(){
 g_boxMode=kBoxFit;g_box={40,20,140,120};g_car=kCar6wa;
 static Shape s;
 static Polys p;
 int a[][5]={{1,-90,2,0,90},{1,-90,1,0,0},{2,90,2,-90,0},{2,90,1,-90,0},{3,0,2,-135,90},{50,45,1,0,0},{50,45,2,-135,-90}};
 for(auto &r:a) for(int n:{0,3,4}) for(int d:{2471,791,394,300,228,212,150,1,0}) {
 Guide g={};g.type=r[0];g.angle=r[1];g.nang=r[2];g.ang[0]=r[3];g.ang[1]=r[4];g.nl=n;g.dist=d;g.distS[0]='0';
 for(int i=0;i<n;i++)g.lanes[i]={i==1?2u:0u,i==1?0:1000,{i==0?-90:i==n-1?90:0},1};
 s=shapeOf(g.type,g.angle,0,0,g.ang,g.nang);
 f15Layout(s,g);
 if(d<=300)assert(s.t[0]==1 && s.t[g.nang*(n?1:4)]==0);
 mergePieces(s,p);
 assert(p.n>0);
 printf("frame %d %d %d %d %d\n",r[0],r[3],r[4],n,d);
 for(unsigned i=0;i<p.n;i++){
 auto &q=p.q[i];q.n=toBoxPoly(q.p,q.n,g_box);assert(q.n>=3);
 printf("%u",q.t);
 for(unsigned j=0;j<q.n;j++){
 auto v=q.p[j];assert(v.x>=0 && v.x<175 && v.y>=0 && v.y<=120);printf(" %d,%d",v.x,v.y);}
 puts("");
 }
 }
}
'''
with tempfile.TemporaryDirectory() as d:
 p=pathlib.Path(d)/'v.cpp';p.write_text(code)
 subprocess.run(['clang++','-std=c++17','-w','-DHUD_F15_6WA_PROFILE','-I',str(ROOT),'-I',str(ROOT/'src'),str(p),'-o',d+'/run'],check=True)
 subprocess.run([d+'/run'],check=True)
