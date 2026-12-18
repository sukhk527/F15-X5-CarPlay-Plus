import subprocess,tempfile,pathlib
from test_hud_init import HARNESS, ROOT
code=HARNESS.split('int main()')[0]+r'''
#include <cassert>
int main(){
  g_boxMode=kBoxFit; g_box={40,20,140,120}; g_car=kCar6wa;
  assert(f15Native()); dFallback=true;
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
    f15Layout(s,g);
    assert(s.n>=marker+6);
    if(n) assert(s.n>marker+6);
    for(unsigned i=0;i<s.n;i++){
      mapBox(s.p[i],s.k[i],g_box);
      for(unsigned j=0;j<s.k[i];j++){
        Pt p=s.p[i][j];
        if(i<marker && n) assert(p.x>=118 && p.x<=154 && p.y>=47 && p.y<=83);
        else if(i<marker) assert(p.x>=105 && p.x<=143 && p.y>=10 && p.y<=48 && p.x-p.y>=56);
        else if(i<s.n-6) assert(p.x>=35 && p.x<=139 && p.y>=1 && p.y<=42);
        else assert(p.x>=60 && p.x<=114 && p.y>=(n?43:35) && p.y<=(n?120:112));
      }
    }
    mergePieces(s,polys);
    if(t==2 && n==0 && angle==90) for(unsigned i=0;i<polys.n;i++){
      auto &q=polys.q[i];q.n=tidy(q.p,q.n);if(q.n<3)continue;for(unsigned j=0;j<q.n;j++)printf("%d,%d ",q.p[j].x,q.p[j].y);puts("");
    }
  }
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
 p.write_text(code)
 subprocess.run(['clang++','-std=c++17','-w','-DHUD_F15_6WA_PROFILE','-I',str(ROOT),'-I',str(ROOT/'src'),str(p),'-o',d+'/run'],check=True)
 subprocess.run([d+'/run'],check=True)
