#include <stdio.h>
#include <string.h>
#include <assert.h>
typedef unsigned char u8;
typedef unsigned u32;
static int en=1,hits;
int rg_debug_log(void){return en;}
u32 now;
u32 rg_now_ms(void){return now;}
void log_text(const char *s){if(strstr(s,"D3 NMEA "))hits++;}
#include "../src/f15motion.h"
int main(void){
 char s[200];const char* data[]={"GPRMC","GPVTG","GPHDT","GPGGA","GNGNS","GPTHS","PASCD","GPGLL"};
 for(int k=0;k<8;k++){
 sprintf(s,"$%s,124.5,T",data[k]);int x=0;
 for(int j=1;s[j];j++)x^=s[j];
 int n=strlen(s);sprintf(s+n,"*%02X",x);n+=3;
 for(int j=0;j<n;j++)d3location((u8*)s,j);
 assert(hits==2*k);d3location((u8*)s,n);d3location((u8*)s,n);assert(hits==2*k+1);
 now+=250;en=0;d3location((u8*)s,n);en=1;
 s[7]^=1;d3location((u8*)s,n);assert(hits==2*k+1);s[7]^=1;
 d3location((u8*)s,n);assert(hits==2*k+2);}
}
