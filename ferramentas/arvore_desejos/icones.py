from PIL import Image,ImageDraw,ImageFilter
import os
N=256;S=4;W=Image.new('RGBA',(N*3,N),(0,0,0,0))
for k,n in enumerate(('criancas','comida','moradia')):
    m=Image.new('RGBA',(N*S,N*S),(0,0,0,0));d=ImageDraw.Draw(m)
    def o(r,c): x=N*S/2; d.ellipse((x-r*S,x-r*S,x+r*S,x+r*S),fill=c)
    o(122,(74,48,26,255));o(118,(228,171,63,255));o(113,(255,217,120,255));o(107,(153,113,65,255));o(102,(250,238,205,255))
    m=m.resize((N,N),Image.LANCZOS); i=Image.open(f'/tmp/ic_{n}.png').convert('RGBA'); i=i.crop(i.getbbox()); e=158/max(i.size); i=i.resize((int(i.width*e),int(i.height*e)),Image.LANCZOS); p=((N-i.width)//2,(N-i.height)//2)
    a=i.getchannel('A'); b=Image.new('L',(N,N));b.paste(a,p); c=b.filter(ImageFilter.MaxFilter(7)); m.paste((74,48,26,255),(0,0),c); m.alpha_composite(i,p); W.paste(m,(k*N,0))
W.save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'icones.png'))
