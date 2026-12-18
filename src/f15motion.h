#include "etilt.h"
/* Passive diagnostics on complete outgoing LocationInformation messages.
   Never send requests or alter the transport. Bound both scan and sample rate. */
static int d3hex(u8 c) {
  if(c>='0' && c<='9')return c-'0';
  if(c>='A' && c<='F')return c-'A'+10;
  if(c>='a' && c<='f')return c-'a'+10;
  return -1;
}
static void d3location(const u8 *p,u32 n) {
  static u32 packets, last[8], seen, valid, bad;
  int debug=rg_debug_log();
  packets++;
  if(n>1024)n=1024;
  for(u32 i=0;i+9<n;i++){
    if(p[i]!='$'||p[i+6]!=',')continue;
    u32 j=1;
    for(;j<=5;j++)if(p[i+j]<'A'||p[i+j]>'Z')break;
    if(j!=6)continue;
    char tag[6];memcpy(tag,p+i+1,5);tag[5]=0;
    const char *keys[]={"RMC","VTG","HDT","GGA","GNS","THS","SCD","GLL"};
    u32 k=0;
    for(;k<8;k++)if(tag[2]==keys[k][0]&&tag[3]==keys[k][1]&&tag[4]==keys[k][2])break;
    if(k==8 || (k==6 && (tag[0]!='P'||tag[1]!='A'))) {
      if(debug && packets<40){char msg[48];snprintf(msg,sizeof msg,"D3 sentence_type=%s",tag);log_text(msg);}
      continue;
    }
    u8 sum=0;
    for(j=i+1;j<n && j<i+145 && p[j]>=32 && p[j]<=126 && p[j]!='$' && p[j]!='*';j++)sum^=p[j];
    if(j+2>=n||p[j]!='*'||d3hex(p[j+1])!=(sum>>4)||d3hex(p[j+2])!=(sum&15)){bad++;continue;}
    valid++;
    u32 now=rg_now_ms();
    if(k==0)eRmc(p+i,j-i,now);
    if(!debug)continue;
    if((seen&(1u<<k)) && now-last[k]<250)continue;
    last[k]=now;seen|=1u<<k;
    char m[168]="D3 NMEA ";
    memcpy(m+8,p+i,j+3-i);m[8+j+3-i]=0;
    log_text(m);
  }
  if(debug && (packets==1 || packets%100==0)){
    char msg[100];snprintf(msg,sizeof msg,"D3 location packets=%u valid=%u checksum_or_partial=%u",packets,valid,bad);log_text(msg);
  }
}
