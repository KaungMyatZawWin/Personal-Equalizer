#include "Sources/Tone.h"
#include <assert.h>
#include <stdio.h>
static double measure(int rate,int hz,float bass,float treble,float woofer) {
    Tone t=makeTone(rate);
    double energy=0;
    for (int i=0;i<rate;i++) {
        float x=.05*sin(2*M_PI*hz*i/rate);
        float frame[]={x,0};
        processFrame(&t,frame,bass,treble,woofer);
        assert(frame[1]==0);
        if (!bass && !treble && !woofer) assert(frame[0]==x);
        if (i>=rate/2) energy+=frame[0]*frame[0];
    }
    return 10*log10(energy*4/rate/.0025);
}
static double gain(int rate,int hz,float bass,float treble) {
    return measure(rate,hz,bass,treble,0);
}
int main(void) {
    for(int rate=44100;rate<=48000;rate+=3900) {
        gain(rate,1000,0,0);
        double deep=measure(rate,60,0,0,.995262);
        printf("Woofer at 60 Hz: %.3f dB\n",deep);
        assert(fabs(deep-6)<.01);
        assert(fabs(measure(rate,1000,0,0,.995262))<.05);
        assert(fabs(measure(rate,60,1,0,.995262)-gain(rate,60,1,0)-6)<.01);
        double low=gain(rate,40,6.943282,0), high=gain(rate,14000,0,2.981);
        printf("%d Hz: bass %.2f dB, treble %.2f dB\n",rate,low,high);
        assert(low>17.5 && high>11);
        assert(fabs(gain(rate,40,0,2.981))<.1 && fabs(gain(rate,14000,2.981,0))<.1);
        for (int step=0;step<=24;step++) {
            double db=step*.5;
            assert(fabs(measure(rate,60,0,0,pow(10,db/20)-1)-db)<.01);
        }
        Tone t=makeTone(rate);
        for(int i=0;i<rate;i++){
            float frame[]={1,i%2 ? 1 : -1};
            processFrame(&t,frame,6.943282,2.981072,2.981072);
            assert(fabs(frame[0])<=1 && fabs(frame[1])<=1);
        }
    }
}
