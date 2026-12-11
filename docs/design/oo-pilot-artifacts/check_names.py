#!/usr/bin/env python3
"""Prototype naming gate: source type names must be PascalCase, no ct_."""
import os,re,sys
ROOTS=['selfhost/ct-ast','lib/core']
def mask(s):
 out=list(s); i=0
 while i<len(s):
  if s[i:i+2]=='//':
   j=s.find('\n',i); j=len(s) if j<0 else j
   for k in range(i,j): out[k]=' '
   i=j
  elif s[i:i+2]=='/*':
   j=s.find('*/',i+2); j=len(s)-2 if j<0 else j
   for k in range(i,j+2):
    if out[k]!='\n': out[k]=' '
   i=j+2
  elif s[i]=='"':
   j=i+1
   while j<len(s):
    if s[j]=='\\': j+=2; continue
    if s[j]=='"': j+=1; break
    j+=1
   for k in range(i,min(j,len(s))):
    if out[k]!='\n': out[k]=' '
   i=j
  else: i+=1
 return ''.join(out)
def main():
 rows=[]; seen=set()
 for root in ROOTS:
  for dp,_,fs in os.walk(root):
   for f in fs:
    if not (f.endswith('.ct') or f.endswith('.h.ct') or f=='main.ct'): continue
    p=os.path.join(dp,f); s=mask(open(p,errors='replace').read())
    for m in re.finditer(r'\b(?:pub\s+)?struct\s+([A-Za-z_]\w*)',s):
     n=m.group(1)
     if n in seen: continue
     seen.add(n)
     if n.startswith('ct_'): rows.append((p,n,'ct-prefix'))
     elif not re.match(r'^[A-Z][A-Za-z0-9]*$',n): rows.append((p,n,'not-pascal'))
 for p,n,rule in sorted(rows): print(f'{rule}\t{p}\t{n}')
 print(f'# total={len(rows)}',file=sys.stderr)
 return 0
if __name__=='__main__': sys.exit(main())
