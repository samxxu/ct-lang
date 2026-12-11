#!/usr/bin/env python3
"""Structural OO pilot check. This is deliberately not a compiler test."""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent

def impl_body(text, impl):
    m = re.search(r'impl\s+'+re.escape(impl)+r'\s*\{', text, re.M)
    if not m: return ''
    a=text.find('{',m.start()); d=0
    for i in range(a,len(text)):
        if text[i]=='{': d+=1
        elif text[i]=='}':
            d-=1
            if d==0: return text[a+1:i]
    return ''

def method_names(text, impl):
    body = impl_body(text, impl)
    return re.findall(r'^\s*pub\s+(?:static\s+)?.*\b([A-Za-z_]\w*)\s*\(', body, re.M)

def check_calltemps(text):
    e=[]
    if 'ct_CallTempsNs' in text: e.append('CallTemps: facade ct_CallTempsNs remains')
    if re.search(r'\bg_calltemps\b', text): e.append('CallTemps: global g_calltemps remains')
    if len(re.findall(r'^impl\s+CallTemps\s*\{', text, re.M)) != 1: e.append('CallTemps: expected one impl CallTemps')
    ms=set(method_names(text,'CallTemps'))
    want={'calltemps_nargtemp','calltemps_set_nargtemp','calltemps_noutconv','calltemps_set_noutconv','calltemps_argtemp_at','calltemps_outconv_at','calltemps_reset'}
    if not want <= ms: e.append('CallTemps: missing methods '+str(sorted(want-ms)))
    if re.search(r'^\s*pub\s+static\s+', text, re.M): e.append('CallTemps: static method remains')
    return e

def check_expr(text):
    e=[]
    if 'ct_ExprCallCheckNs' in text or 'ct_ExprCallCheck' in text: e.append('ExprCallCheck: ct_/facade remains')
    if 'struct ct_ExprCallCheck *host' in text: e.append('ExprCallCheck: host parameter remains')
    if len(re.findall(r'^impl\s+ExprCallCheck\s*\{', text, re.M)) != 1: e.append('ExprCallCheck: expected one inherent impl')
    ms=set(method_names(text,'ExprCallCheck'))
    want={'arity_check','map_arity','argtype_mismatch','argtype_check','argtype_check_static','record_call','recv_mut_check'}
    if not want <= ms: e.append('ExprCallCheck: missing methods '+str(sorted(want-ms)))
    if 'pub static struct ExprCallCheck *get()' not in text: e.append('ExprCallCheck: missing get()')
    return e

def main():
    cases=[('CallTemps',ROOT/'CallTemps.h.ct',check_calltemps),('ExprCallCheck',ROOT/'ExprCallCheck.h.ct',check_expr)]
    bad=0
    for n,p,fn in cases:
        errs=fn(p.read_text())
        if errs:
            bad+=1
            print('FAIL',n)
            for x in errs: print(' -',x)
        else: print('PASS',n)
    # negative fixtures must fail the same checks
    for n,p,fn in [('CallTemps-bad',ROOT/'fixtures/CallTemps.bad.ct',check_calltemps),('ExprCallCheck-bad',ROOT/'fixtures/ExprCallCheck.bad.ct',check_expr)]:
        if not p.exists(): continue
        errs=fn(p.read_text())
        print(('NEG-PASS' if errs else 'NEG-FAIL'),n,('expected failure' if errs else 'did not fail'))
        if not errs: bad+=1
    return 1 if bad else 0
if __name__=='__main__': sys.exit(main())
