"""release.py X.Y — архіў dist/*.zip і .sha256"""
import sys,os,zipfile,hashlib
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); v=sys.argv[1]; N=f'DarkQueenOfMortholme_Belarusian_v{v}'
os.makedirs(R+'/dist',exist_ok=True); z=f'{R}/dist/{N}.zip'; items=[]
for f in sorted(os.listdir(R+'/installer')): items.append((f,open(f'{R}/installer/{f}','rb').read().replace(b'{VERSION}',v.encode())))
for d,_,fs in os.walk(R+'/mod/belarusizatar'):
    for f in sorted(fs): p=os.path.join(d,f); items.append(('files/'+os.path.relpath(p,R+'/mod').replace(os.sep,'/'),open(p,'rb').read()))
with zipfile.ZipFile(z,'w',zipfile.ZIP_DEFLATED) as Z:
    for n,b in items: i=zipfile.ZipInfo(N+'/'+n,(2026,12,27,0,0,0)); i.compress_type=zipfile.ZIP_DEFLATED; Z.writestr(i,b)
h=hashlib.sha256(open(z,'rb').read()).hexdigest(); open(z+'.sha256','w',newline='\n').write(f'{h}  {N}.zip\n'); print(len(items),os.path.getsize(z),h)
