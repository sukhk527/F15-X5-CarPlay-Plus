import subprocess,tempfile,pathlib
from test_hud_init import HARNESS, ROOT
code=HARNESS.split('int main()')[0]+r'''
#include <cassert>
int main(){
  g_boxMode=kBoxFit; g_box={40,20,140,120}; g_car=kCar6wa;g_concave=true;
  assert(f15Native());
  static Shape s;
  static Polys polys;
  Guide g={};
  for(unsigned i=0;i<8;i++) g.lanes[i]={2,0,{0},1};
  Lane cases[4][4]={
    {{0,1000,{-90},1},{0,1000,{0},1},{2,0,{90},1}},
    {{0,1000,{-90},1},{2,0,{},0},{0,1000,{90},1}},
    {{0,1000,{0},1},{0,1000,{0},1},{2,45,{},0}},
    {{0,1000,{0},1},{0,1000,{0},1},{0,1000,{0},1},{2,45,{},0}}};
  for(unsigned t=0;t<54;t++) for(unsigned k=0;k<13;k++) for(int angle=-90;angle<=90;angle+=45){
    unsigned n=k<9?k:k==12?4:3;
    for(unsigned l=0;l<n;l++)g.lanes[l]=k<9?Lane{2,0,{0},1}:cases[k-9][l];
    g.type=t; g.nl=n; g.angle=angle;
    s=shapeOf(t,angle,0,0,g.ang,0);
    unsigned marker=s.n;

    static Shape base;
    base=s;
    for(unsigned phase: {0u,3u}) for(unsigned d: {801u,800u,274u,91u,30u,480u,301u,300u,150u,1u,0u}){
      g.phase=phase;unsigned range=phase==3?800:300;g.dist=d;g.distS[0]='0';
      s=base;
      f15Layout(s,g);
      bool near=t!=11 && t!=12 && d<=range;
      assert(dClose(g)==near);
      unsigned bar=dBar(g);
      assert(bar==(near?(12*d+range-1)/range:0));
      if(bar)assert(s.p[s.n-1][0].x==42 && s.p[s.n-1][2].x==49 && s.p[s.n-1][0].y==24 && s.p[s.n-1][2].y==24+7*bar);
      unsigned end=s.n-(bar?bar==12?1:4:0);
      bool repl=near && (n||t==1||t==2||t==3||t==49||t==50||t==6||t==7||t==19||(t>=28&&t<=46));
      assert(end>=(repl?1:7)+(n?1:0));
      unsigned picks=0;for(unsigned z=0;z<n;z++)if(g.lanes[z].status)picks++;
      unsigned road=end;
      if(n&&!repl){
        unsigned count=1+2*picks+(n<=5?2:1)*(n-1);
        assert(end>=count+6);road=end-count;
        assert(s.t[road]==1);
        for(unsigned z=1;z<count;z++)assert(s.t[road+z]==(z<=picks?3:z<=2*picks?4:5));
      }
      for(unsigned i=0;i<s.n;i++){
        mapBox(s.p[i],s.k[i],g_box);
        for(unsigned j=0;j<s.k[i];j++){
          Pt p=s.p[i][j];
          assert(p.x>=0 && p.x<175 && p.y>=0 && p.y<=120);
          if(i>=end) assert(p.x>=12 && p.x<=19);
          else assert(p.x>19);
          if(!repl && n && i>=road && i<end)assert(p.y>=100 && p.y<=119);
          if(!repl && n && i>=road-6 && i<road)assert(p.y>=44 && p.y<=96);
          if(n && repl && i<marker)assert(p.y<=60);
          if(repl && i>=marker && i<end)assert(p.y>=66);
        }
      }
    }
  }
  g.phase=0;g.type=2;g.dist=301;g.nl=0;dUpper=true;
  assert(dCruise(g));
  g.nl=1;assert(!dCruise(g));g.dist=200;dFallback=true;
  assert(!dClose(g)&&!dBar(g));g.nl=0;g.dist=301;assert(!dCruise(g));
  s.n=0;f15OpenArrow(s);mergePieces(s,polys);
  assert(polys.n==1 && polys.q[0].n==14);
  auto &q=polys.q[0];assert(toBoxPoly(q.p,q.n,g_box)==14);
  Pt expected[]={{60,62},{87,35},{114,62},{99,62},{99,112},{95,112},{95,58},{104,58},{87,41},{70,58},{79,58},{79,112},{75,112},{75,62}};
  for(unsigned j=0;j<14;j++)assert(samePt(q.p[j],expected[j]));
  f15Legacy=true;assert(!f15Native());
  f15Legacy=false;g_box.x0=55;assert(!f15Native());
}
'''
with tempfile.TemporaryDirectory() as d:
 p=pathlib.Path(d)/'v.cpp'
 p.write_text('#include <initializer_list>\n'+code)
 subprocess.run(['clang++','-std=c++17','-w','-DHUD_F15_6WA_PROFILE','-I',str(ROOT),'-I',str(ROOT/'src'),str(p),'-o',d+'/run'],check=True)
 subprocess.run([d+'/run'],check=True)
