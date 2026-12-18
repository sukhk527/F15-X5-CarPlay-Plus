#include <stdio.h>
#include <string.h>
#include <assert.h>
typedef unsigned char u8;
typedef unsigned u32;
#include "../src/etilt.h"
#define FEED(t,v) eRmc((const u8*)v,sizeof(v)-1,t)
int main(){
 FEED(1000,"$GPRMC,,A,,,,,20,358.0");assert(eReadTilt(1000)==0);
 FEED(2000,"$GPRMC,,A,,,,,20,12.0");assert(eReadTilt(2000)==-15);
 FEED(3000,"$GPRMC,,A,,,,,20,26.0");assert(eReadTilt(3000)==-30);
 assert(eReadTilt(4700)==0);
 FEED(5000,"$GPRMC,,A,,,,,20,12.0");assert(eReadTilt(5000)==0);
 FEED(6000,"$GPRMC,,A,,,,,20,355.0");assert(eReadTilt(6000)==15);
 FEED(7000,"$GPRMC,,V,,,,,20,338.0");assert(eReadTilt(7000)==0);
 FEED(8000,"$GPRMC,,A,,,,,0.5,315.0");assert(eReadTilt(8000)==0);
 char s[512];unsigned t;
 while(scanf("%u %500s",&t,s)==2){eRmc((u8*)s,strlen(s),t);printf("%u %d\n",t,eReadTilt(t));}
}
