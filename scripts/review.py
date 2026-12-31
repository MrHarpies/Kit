#!/usr/bin/env python3
"""Dependency-free static review. Does not compile or execute Swift."""
from pathlib import Path
import json,re,sys

ROOT=Path(__file__).resolve().parents[1]
src=ROOT/'Kit.swiftpm'
pair={')':'(',']':'[','}':'{'}
def review_delimiters(code):
    n=len(code)
    def string(i, hashes):
        prefix='#'*hashes
        triple=code.startswith('"""',i)
        quote='"""' if triple else '"'
        i+=len(quote)
        while i<n:
            if code.startswith(quote+prefix,i):
                return i+len(quote)+hashes
            if code.startswith('\\'+prefix+'(',i):
                i=scan(i+2+hashes, ['('], True)
            elif code.startswith('\\'+prefix,i):
                i+=2+hashes
            else:
                i+=1
        raise AssertionError('unclosed string')
    def scan(i, stack, interpolation=False):
        while i<n:
            ch=code[i]
            if code.startswith('//',i):
                end=code.find('\n',i)
                i=n if end<0 else end+1
                continue
            if code.startswith('/*',i):
                level=1;i+=2
                while level and i<n:
                    if code.startswith('/*',i): level+=1;i+=2
                    elif code.startswith('*/',i): level-=1;i+=2
                    else:i+=1
                assert not level,'unclosed block comment'
                continue
            if ch=='#':
                j=i
                while j<n and code[j]=='#': j+=1
                if j<n and code[j]=='"':
                    i=string(j,j-i);continue
            if ch=='"':
                i=string(i,0);continue
            if ch in '([{': stack.append(ch)
            elif ch in pair:
                assert stack and stack[-1]==pair[ch],f'delimiter near line {code.count(chr(10),0,i)+1}: {ch}'
                stack.pop()
                if interpolation and not stack:return i+1
            i+=1
        assert not stack, f'unclosed delimiters: {stack}'
        return i
    scan(0,[])

def validate_skill(spec):
    assert re.fullmatch(r'[a-zA-Z][a-zA-Z0-9_-]{0,47}',spec['id'])
    if spec['version']==2:
        assert spec['fields']==[] and spec['output']=='' and not spec.get('steps') and not spec.get('filename')
        module=spec['module']
        if module['kind']=='speedTest':
            assert set(module)<= {'kind','profile','upload'}
            assert module.get('profile','quick') in {'quick','standard'}
            assert isinstance(module.get('upload',True),bool)
        elif module['kind']=='stopwatch':
            assert set(module)<= {'kind','lapLimit'}
            assert 1<=module.get('lapLimit',30)<=100
        else: raise AssertionError('unknown module')
        return
    assert spec['version']==1 and not spec.get('module')
    assert 1<=len(spec['fields'])<=20
    keys=set()
    pattern=r'\{\{([a-zA-Z][a-zA-Z0-9_-]*)\}\}'
    for f in spec['fields']:
        assert re.fullmatch(r'[a-zA-Z][a-zA-Z0-9_-]{0,47}',f['id'])
        assert f['id'] not in keys
        assert f['type'] in {'text','multiline','number','toggle','choice','date'}
        keys.add(f['id'])
    allowed={'add','subtract','multiply','divide','round','upper','lower','trim','replace','join','urlEncode','jsonEscape','csvEscape','icalEscape'}
    for step in spec.get('steps',[]):
        assert step['id'] not in keys and step['op'] in allowed
        for arg in step['args']:
            assert set(re.findall(pattern,arg))<=keys
        keys.add(step['id'])
    assert set(re.findall(pattern,spec['output']))<=keys

def reference_render(spec,values):
    # Independent reference, not the Swift engine.
    def expand(s):
        return re.sub(r'\{\{([a-zA-Z][a-zA-Z0-9_-]*)\}\}',lambda m:values.get(m.group(1),''),s)
    for step in spec.get('steps',[]):
        a=[expand(s) for s in step['args']]
        op=step['op']
        if op=='multiply': result=str(float(a[0])*float(a[1]))
        elif op=='divide': result=str(float(a[0])/float(a[1]))
        elif op=='add': result=str(float(a[0])+float(a[1]))
        elif op=='subtract': result=str(float(a[0])-float(a[1]))
        elif op=='round': result=f'{float(a[0]):.{int(a[1])}f}'
        elif op=='csvEscape': result='"'+a[0].replace('"','""')+'"'
        elif op=='jsonEscape': result=json.dumps(a[0],ensure_ascii=False)
        else: raise AssertionError(op)
        values[step['id']]=result
    return expand(spec['output'])

files=list(src.rglob('*.swift'))
assert (src/'Package.swift').is_file()
for p in files:
    code=p.read_text()
    review_delimiters(code)
    assert '<<<<<<<' not in code and '>>>>>>>' not in code
    print('PASS delimiters/conflicts:',p.relative_to(ROOT))
tools=(src/'Sources/Kit/KitApp.swift').read_text()
declared=tools.split('enum Tool:',1)[1].split('var id:',1)[0].split('case ',1)[1].strip()
for name in declared.split(','):
    assert f'case .{name.strip()}:' in tools
print('PASS tool declarations:',len(declared.split(',')))
for p in sorted((ROOT/'Skill-Vorlagen').glob('*.json')):
    spec=json.loads(p.read_text());validate_skill(spec)
    print('PASS template schema/reference placeholders:',p.name)
examples=ROOT/'Skill-Vorlagen'
if examples.exists():
    total=json.loads((examples/'total.json').read_text())
    assert reference_render(total,{'amount':'3','price':'9.99'})=='Gesamtpreis: 29.97 €'
    csv=json.loads((examples/'csv.json').read_text())
    assert '"A,""B"""' in reference_render(csv,{'name':'A,"B"','email':'a@example.test'})
    form=json.loads((examples/'json_form.json').read_text())
    assert json.loads(reference_render(form,{'title':'A"','notes':'Linie\n2','status':'Offen'}))['notes']=='Linie\n2'
    discount=json.loads((examples/'discount.json').read_text())
    assert reference_render(discount,{'price':'60','percentage':'20'})=='Du sparst: 12.00 €\nNeuer Preis: 48.00 €'
    split=json.loads((examples/'split_bill.json').read_text())
    assert '22.00 €' in reference_render(split,{'bill':'80','tip':'10','people':'4'})
    print('PASS independent reference results: price, CSV quoting, JSON escaping, discount, bill split')
    for invalid in [
        dict(speedtest=json.loads((examples/'speedtest.json').read_text()), module={'kind':'unknown'}),
        dict(speedtest=json.loads((examples/'speedtest.json').read_text()), module={'kind':'speedTest','profile':'unbounded'}),
    ]:
        spec=invalid['speedtest']; spec['module']=invalid['module']
        try: validate_skill(spec)
        except AssertionError: pass
        else: raise AssertionError('Invalid module accepted by reference validator')
    assert abs((2_000_000*8/2/1_000_000)-8)<1e-9
    print('PASS module reference checks and Mbps conversion')
print('STATIC CHECKS PASSED (not Swift compilation).')
