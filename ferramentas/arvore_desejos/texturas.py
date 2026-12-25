import numpy as np
from PIL import Image
g=np.random.default_rng(4)
def ruido(n,fx,fy):
    """Ruído de valor suave que se repete."""
    a=g.random((fy,fx)); y=np.arange(n)/n*fy;x=np.arange(n)/n*fx; y0=y.astype(int);x0=x.astype(int);ty=y-y0;tx=x-x0;ty=ty*ty*(3-2*ty);tx=tx*tx*(3-2*tx)
    A=a[y0%fy][:,x0%fx];B=a[y0%fy][:,(x0+1)%fx];C=a[(y0+1)%fy][:,x0%fx];D=a[(y0+1)%fy][:,(x0+1)%fx]
    return (A*(1-tx)+B*tx)*(1-ty[:,None])+(C*(1-tx)+D*tx)*ty[:,None]
def am(im,y,x):
    n=im.shape[0];return im[np.mod(y,n).astype(int),np.mod(x,n).astype(int)]
n=512
# Casca: estrias longas no sentido do galho (v = y), com desvio ondulado.
Y,X=np.meshgrid(np.arange(n),np.arange(n),indexing='ij'); on=(ruido(n,4,3)-.5)*70+(ruido(n,8,8)-.5)*18
e1=ruido(n,22,4);e2=ruido(n,46,9);e3=ruido(n,96,20)
h=am(e1,Y,X+on)*.5+am(e2,Y,X+on)*.33+am(e3,Y,X+on)*.17; h=(h-h.min())/(h.max()-h.min())
r=1-np.abs(am(ruido(n,14,3),Y,X+on)*2-1); racha=np.clip((r-.86)/.14,0,1)**1.2
alt=np.clip(h*1.0-racha*.55,0,1); tom=.60+.50*alt+.10*(ruido(n,6,6)-.5); 
q=np.round(alt*6)/6; tom=tom*.7+(.60+.50*q)*.3
c=np.stack([tom*1.0,tom*(.97+.03*alt),tom*(.93+.07*alt),alt],-1); Image.fromarray((np.clip(c,0,1)*np.array([225,225,225,255])).astype('uint8'),'RGBA').save(__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/casca.png')
# Pedra: calcário com manchas e furinhos.
n=256; m=ruido(n,4,4)*.4+ruido(n,9,9)*.3+ruido(n,22,22)*.2+ruido(n,60,60)*.1; f=np.clip((ruido(n,70,70)-.80)/.2,0,1)*(ruido(n,7,7)>.42); v=1-np.abs(ruido(n,5,5)*2-1); v=np.clip((v-.955)/.045,0,1)*.5
alt=np.clip(.55+(m-.5)*.9-f*.45-v*.35,0,1); tom=.80+.30*(alt-.5)+.10*(m-.5); c=np.stack([tom,tom*.985,tom*.955,alt],-1)*[255,255,255,255]; Image.fromarray(np.clip(c,0,255).astype('uint8'),'RGBA').save(__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/pedra.png')
# Metal: patina gasta.
m=ruido(n,6,6)*.5+ruido(n,15,15)*.3+ruido(n,40,40)*.2; tom=.86+.35*(m-.5); c=np.stack([tom,tom,tom,m],-1); Image.fromarray((np.clip(c,0,1)*255).astype('uint8'),'RGBA').save(__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/metal.png')
