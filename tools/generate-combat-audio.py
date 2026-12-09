"""Original stylized game audio cues; no external samples."""
import math
import random
import struct
import wave
from pathlib import Path

RATE=22050
def generate(out):
    folder=Path(out)/"sound"/"lastcolony"
    folder.mkdir(parents=True,exist_ok=True)
    for name,duration in {"shot":.23,"reload":.36,"ready":.16,"empty":.09}.items():
        rng=random.Random(45)
        samples=[]
        for i in range(round(RATE*duration)):
            t=i/RATE
            fade=min(1.,t/.002,(duration-t)/.012)
            if name=="shot":
                value=.45*rng.uniform(-1,1)*math.exp(-t*24)+.32*math.sin(2*math.pi*140*t)*math.exp(-t*20)
            elif name=="reload":
                value=sum(.32*math.sin(2*math.pi*f*(t-start))*math.exp(-(t-start)*48)
                          for start,f in ((0,430),(.15,650),(.27,390)) if t>=start)
            else:
                value=.28*math.sin(2*math.pi*(720 if name=="ready" else 270)*t)*math.exp(-t*35)
            samples.append(round(32767*max(-1.,min(1.,value*fade))))
        with wave.open(str(folder/(name+".wav")),"wb") as audio:
            audio.setnchannels(1)
            audio.setsampwidth(2)
            audio.setframerate(RATE)
            audio.writeframes(struct.pack("<"+"h"*len(samples),*samples))
