#!/usr/bin/env python3
"""S1b: source spans for control-flow selected nodes.

Extends the return/goto pass to if/while/for/switch/match: locate the keyword on
the node line, match its condition parentheses, then consume the body (a brace
block or a single statement ending in `;`).  Expression nodes still wait for AST
end-position facts.
"""
import os
import re
import sys

KINDS = ("if", "while", "for", "switch", "match")



def _brace_end(lines, i, j):
    depth = 0
    state = "code"
    ii, jj = i, j
    while ii < len(lines):
        s = lines[ii]
        while jj < len(s):
            ch = s[jj]
            nxt = s[jj + 1] if jj + 1 < len(s) else ""
            if state == "code":
                if ch == "/" and nxt == "/":
                    state = "line"; jj += 2; continue
                if ch == "/" and nxt == "*":
                    state = "block"; jj += 2; continue
                if ch == '"':
                    state = "str"; jj += 1; continue
                if ch == "'":
                    state = "char"; jj += 1; continue
                if ch == "{":
                    depth += 1
                elif ch == "}":
                    depth -= 1
                    if depth == 0:
                        return ii + 1, jj + 1
                jj += 1
                continue
            if state == "line":
                break
            if state == "block":
                if ch == "*" and nxt == "/":
                    state = "code"; jj += 2; continue
                jj += 1
                continue
            if state == "str":
                if ch == "\\":
                    jj += 2; continue
                if ch == '"':
                    state = "code"
                jj += 1
                continue
            if state == "char":
                if ch == "\\":
                    jj += 2; continue
                if ch == "'":
                    state = "code"
                jj += 1
                continue
        ii += 1
        jj = 0
        if state == "line":
            state = "code"
    return None


def scan(lines, line, kw, occ):
    # line 1-based; find nth keyword occurrence on line
    s=lines[line-1]
    ms=list(re.finditer(r'\b'+kw+r'\b',s))
    if not ms: return (None,'nokw')
    m=ms[min(occ,len(ms)-1)]
    # find '(' after keyword at code (naive skip comments/strings on same line)
    # we'll scan from m.end()
    i=line-1; j=m.end(); state='code'; depth=0; paren_seen=False
    while i<len(lines):
        s=lines[i]
        while j<len(s):
            ch=s[j]; nxt=s[j+1] if j+1<len(s) else ''
            if state=='code':
                if ch=='/' and nxt=='/': state='line'; j+=2; continue
                if ch=='/' and nxt=='*': state='block'; j+=2; continue
                if ch=='"': state='str'; j+=1; continue
                if ch=="'": state='char'; j+=1; continue
                if not paren_seen:
                    if ch=='(':
                        paren_seen=True; depth=1; j+=1; continue
                    if ch==';' or ch=='{': return (None,'noparen')
                    j+=1; continue
                # inside condition parens
                if ch=='(': depth+=1
                elif ch==')':
                    depth-=1
                    if depth==0:
                        # after condition, find body
                        j+=1
                        # skip whitespace/comments; find { or ;
                        while i<len(lines):
                            s2=lines[i]
                            while j<len(s2):
                                c=s2[j]; n2=s2[j+1] if j+1<len(s2) else ''
                                if c in ' \t\r\n': j+=1; continue
                                if c=='/' and n2=='/': state='line'; break
                                if c=='/' and n2=='*': state='block'; break
                                break
                            if state == 'line':
                                i+=1; j=0; state='code'; continue
                            if state == 'block':
                                # handle block comment quickly
                                while i<len(lines):
                                    s3=lines[i]
                                    while j<len(s3):
                                        if s3.startswith('*/',j): state='code'; j+=2; break
                                        j+=1
                                    if state=='code': break
                                    i+=1; j=0
                                continue
                            break
                        if i>=len(lines): return (None,'nobody')
                        s2=lines[i]
                        c=s2[j] if j<len(s2) else ''
                        if c=='{':
                            # brace match from here
                            depth2=0; st='code'; ii=i; jj=j
                            while ii<len(lines):
                                s3=lines[ii]
                                while jj<len(s3):
                                    c2=s3[jj]; n3=s3[jj+1] if jj+1<len(s3) else ''
                                    if st=='code':
                                        if c2=='/' and n3=='/': st='line'; jj+=2; continue
                                        if c2=='/' and n3=='*': st='block'; jj+=2; continue
                                        if c2=='"': st='str'; jj+=1; continue
                                        if c2=="'": st='char'; jj+=1; continue
                                        if c2=='{': depth2+=1
                                        elif c2=='}':
                                            depth2-=1
                                            if depth2==0:
                                                return ({'start_line':line,'start_col':m.start()+1,'end_line':ii+1,'end_col':jj+1},'ok')
                                        jj+=1; continue
                                    if st=='line': break
                                    if st=='block':
                                        if c2=='*' and n3=='/': st='code'; jj+=2; continue
                                        jj+=1; continue
                                    if st=='str':
                                        if c2=='\\': jj+=2; continue
                                        if c2=='"': st='code'
                                        jj+=1; continue
                                    if st=='char':
                                        if c2=='\\': jj+=2; continue
                                        if c2=="'": st='code'
                                        jj+=1; continue
                                ii+=1; jj=0
                                if st=='line': st='code'
                            return (None,'bracefail')
                        else:
                            # single statement: find ';' at depth0
                            depth2=0; st='code'; ii=i; jj=j
                            while ii<len(lines):
                                s3=lines[ii]
                                while jj<len(s3):
                                    c2=s3[jj]; n3=s3[jj+1] if jj+1<len(s3) else ''
                                    if st=='code':
                                        if c2=='/' and n3=='/': st='line'; jj+=2; continue
                                        if c2=='/' and n3=='*': st='block'; jj+=2; continue
                                        if c2=='"': st='str'; jj+=1; continue
                                        if c2=="'": st='char'; jj+=1; continue
                                        if c2=='{' and depth2==0:
                                            e = _brace_end(lines, ii, jj)
                                            if e is not None:
                                                return ({'start_line':line,'start_col':m.start()+1,'end_line':e[0],'end_col':e[1]},'ok')
                                            return (None,'bracefail')
                                        if c2 in '([{': depth2+=1
                                        elif c2 in ')]}':
                                            if depth2>0: depth2-=1
                                        elif c2==';' and depth2==0:
                                            return ({'start_line':line,'start_col':m.start()+1,'end_line':ii+1,'end_col':jj+1},'ok')
                                        jj+=1; continue
                                    if st=='line': break
                                    if st=='block':
                                        if c2=='*' and n3=='/': st='code'; jj+=2; continue
                                        jj+=1; continue
                                    if st=='str':
                                        if c2=='\\': jj+=2; continue
                                        if c2=='"': st='code'
                                        jj+=1; continue
                                    if st=='char':
                                        if c2=='\\': jj+=2; continue
                                        if c2=="'": st='code'
                                        jj+=1; continue
                                ii+=1; jj=0
                                if st=='line': st='code'
                            return (None,'semicolonfail')
                    j+=1; continue
                j+=1; continue
            if state=='line': break
            if state=='block':
                if ch=='*' and nxt=='/': state='code'; j+=2; continue
                j+=1; continue
            if state=='str':
                if ch=='\\': j+=2; continue
                if ch=='"': state='code'
                j+=1; continue
            if state=='char':
                if ch=='\\': j+=2; continue
                if ch=="'": state='code'
                j+=1; continue
        i+=1; j=0
        if state=='line': state='code'
    return (None,'eof')



def apply(data, root):
    for unit in data.get("units", []):
        path = os.path.join(root, unit.get("path", ""))
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except OSError:
            lines = []
        used = {}
        for node in unit.get("nodes", []):
            kind = node.get("kind")
            if kind not in KINDS:
                continue
            ln = node.get("line") or 0
            if not (1 <= ln <= len(lines)):
                continue
            key = (ln, kind)
            occ = used.get(key, 0)
            used[key] = occ + 1
            span, _status = scan(lines, ln, kind, occ)
            if span:
                node["span"] = {
                    "file": unit.get("path"),
                    "line": span["start_line"],
                    "col": span["start_col"],
                    "end_line": span["end_line"],
                    "end_col": span["end_col"],
                }
    return data


if __name__ == "__main__":
    print("audit_control_spans: use apply() from ct_audit_all.py")
    sys.exit(0)
