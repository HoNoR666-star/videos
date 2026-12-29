# 扫描本文件夹里的视频，重新生成 index.html
# 用法：在 PowerShell 里执行  pwsh -File .\更新视频列表.ps1
# 新增/删除视频后跑一次即可，不需要手动改文件名。

$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$exts = @('.mp4', '.webm', '.ogg', '.mov', '.m4v', '.mkv', '.avi')

$files = Get-ChildItem -LiteralPath $dir -Recurse -File |
    Where-Object { $exts -contains $_.Extension.ToLower() } |
    Sort-Object Name

$items = foreach ($f in $files) {
    $rel = $f.FullName.Substring($dir.Length + 1) -replace '\\', '/'
    $name = $f.Name
    # 每段单独编码，保留路径分隔符
    $enc = ($rel -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
    $size = if ($f.Length -ge 1MB) { '{0:N1} MB' -f ($f.Length / 1MB) } else { '{0:N0} KB' -f ($f.Length / 1KB) }
    $date = $f.LastWriteTime.ToString('yyyy-MM-dd')
    "      { name: `"$($name -replace '"', '\"')`", src: `"$enc`", size: `"$size`", date: `"$date`" },"
}

$itemsText = ($items -join "`n").TrimEnd(',')

$html = @"
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>视频列表</title>
<style>
  *{box-sizing:border-box}
  body{margin:0;padding:32px 24px 56px;background:#0f1115;color:#e8eaed;
       font-family:system-ui,-apple-system,"Segoe UI","Microsoft YaHei",sans-serif}
  header{max-width:1400px;margin:0 auto 28px}
  h1{margin:0 0 6px;font-size:24px;font-weight:600;letter-spacing:.5px}
  .sub{color:#8b93a1;font-size:13px}
  .grid{max-width:1400px;margin:0 auto;display:grid;
        grid-template-columns:repeat(auto-fill,minmax(320px,1fr));gap:22px}
  .card{background:#171a21;border:1px solid #262b36;border-radius:14px;overflow:hidden;
        transition:border-color .2s,transform .2s}
  .card:hover{border-color:#3b4a6b;transform:translateY(-2px)}
  video{width:100%;display:block;background:#000;aspect-ratio:16/9}
  .meta{padding:12px 14px 14px}
  .name{font-size:14px;line-height:1.5;word-break:break-all;margin-bottom:6px}
  .info{display:flex;justify-content:space-between;gap:8px;color:#8b93a1;font-size:12px}
  .empty{color:#8b93a1;line-height:1.9;max-width:640px;margin:0 auto;text-align:center}
  code{background:#1d222c;padding:2px 6px;border-radius:5px;font-size:12px}
</style>
</head>
<body>
<header>
  <h1>视频列表</h1>
  <div class="sub" id="sub"></div>
</header>
<div id="list" class="grid"></div>

<script>
  const videos = [
$itemsText
  ];

  const list = document.getElementById('list');
  document.getElementById('sub').textContent = videos.length
    ? `共 ${videos.length} 个视频`
    : '';

  if (!videos.length) {
    list.outerHTML = '<p class="empty">这个文件夹里还没有视频。<br>放入视频后，运行一次 <code>更新视频列表.ps1</code> 就会刷新本页。</p>';
  } else {
    videos.forEach(v => {
      const card = document.createElement('div');
      card.className = 'card';

      const video = document.createElement('video');
      video.controls = true;
      video.preload = 'metadata';
      video.playsInline = true;
      video.src = v.src;

      const meta = document.createElement('div');
      meta.className = 'meta';

      const name = document.createElement('div');
      name.className = 'name';
      name.textContent = v.name;

      const info = document.createElement('div');
      info.className = 'info';
      const size = document.createElement('span');
      size.textContent = v.size;
      const date = document.createElement('span');
      date.textContent = v.date;
      info.append(size, date);

      meta.append(name, info);
      card.append(video, meta);
      list.append(card);
    });
  }
</script>
</body>
</html>
"@

$out = Join-Path $dir 'index.html'
[System.IO.File]::WriteAllText($out, $html, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "已生成 $out ，共 $($files.Count) 个视频。"