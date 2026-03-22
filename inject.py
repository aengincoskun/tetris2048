filepath = '/Users/aenginc/Downloads/workspaces/claude/tetris2048/tetris2048.html'

with open(filepath, 'r', encoding='utf-8') as fh:
    content = fh.read()

results = []

# Step 2: Debug panel before </body>
panel = ('<div id="debugPanel" style="position:fixed;right:10px;top:60px;width:260px;background:#0a0a1a;border:1px solid #7b2fff;border-radius:8px;padding:10px;font-family:monospace;color:#fff;overflow-y:auto;max-height:85vh;z-index:900;display:flex;flex-direction:column;">'
         '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">'
         '<span style="color:#00f5ff;font-size:12px;">DEBUG</span>'
         '<button onclick="document.getElementById(\'debugLog\').innerHTML=\'\' " style="background:#7b2fff;border:none;color:#fff;padding:2px 8px;border-radius:4px;cursor:pointer;font-size:11px;">CLEAR</button>'
         '</div>'
         '<div id="debugLog" style="overflow-y:auto;flex:1;"></div>'
         '</div>'
         '<button id="debugToggle" onclick="var p=document.getElementById(\'debugPanel\');p.style.display=p.style.display===\'none\'?\' flex\':\'none\'" style="position:fixed;top:10px;right:10px;z-index:999;background:#7b2fff;border:none;color:#fff;padding:4px 10px;border-radius:4px;cursor:pointer;font-size:11px;">DEBUG</button>')
if '</body>' in content:
    content = content.replace('</body>', panel + chr(10) + '</body>')
    results.append('Step2 OK')
else:
    results.append('Step2 ERR')

# Step 5: debugSnapshot fn
fn = 'var _dbgCount=0;function debugSnapshot(b,a){var log=document.getElementById("debugLog");if(!log)return;_dbgCount++;var card=document.createElement("div");card.style.cssText="margin-bottom:8px;border:1px solid #3a1a6e;border-radius:6px;padding:6px;";var ts=new Date().toTimeString().slice(0,8);card.innerHTML="<div style=\'font-size:10px;color:#ff2d9b;margin-bottom:3px;\'>Clear #"+_dbgCount+" "+ts+"</div><div style=\'display:flex;gap:4px;\'><div style=\'flex:1\'><div style=\'font-size:9px;color:#888;\'>BEFORE</div><img src=\'"+b+"\' style=\'width:100%;border-radius:3px;cursor:pointer;\' onclick=\'window.open(this.src)\'></div><div style=\'flex:1\'><div style=\'font-size:9px;color:#888;\'>AFTER</div><img src=\'"+a+"\' style=\'width:100%;border-radius:3px;cursor:pointer;\' onclick=\'window.open(this.src)\'></div></div>";log.insertBefore(card,log.firstChild);while(log.children.length>10)log.removeChild(log.lastChild);}'
if '</script>' in content:
    content = content.replace('</script>', fn + chr(10) + '</script>', 1)
    results.append('Step5 OK')
else:
    results.append('Step5 ERR')

# Step 3: BEFORE snapshot
bc = '  var _dbgBefore = (document.getElementById("debugLog")) ? canvas.toDataURL("image/jpeg",0.5) : null;'
if 'function clearRows() {' + chr(10) in content:
    content = content.replace('function clearRows() {' + chr(10), 'function clearRows() {' + chr(10) + bc + chr(10), 1)
    results.append('Step3 OK')
else:
    results.append('Step3 ERR')

# Step 4: AFTER snapshot
ac = ('  var _dbgAfter = (document.getElementById("debugLog")) ? canvas.toDataURL("image/jpeg",0.5) : null;' + chr(10) +
      '  if (_dbgBefore && _dbgAfter) debugSnapshot(_dbgBefore, _dbgAfter);')
if '  return n;' + chr(10) + '}' in content:
    content = content.replace('  return n;' + chr(10) + '}', ac + chr(10) + '  return n;' + chr(10) + '}', 1)
    results.append('Step4 OK')
else:
    results.append('Step4 ERR')

with open(filepath, 'w', encoding='utf-8') as fh:
    fh.write(content)

for r in results:
    print(r)
print('DONE lines:', content.count(chr(10)) + 1)
