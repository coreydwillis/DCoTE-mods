---
title: Home
description: "Modding tools, 3D level editor, script toolchain, and documentation for Call of Cthulhu: Dark Corners of the Earth on Windows, macOS, and Linux."
---

<div class="hero">
  <div class="hero-header">
    <img class="hero-icon" src="{{ '/assets/img/icon.svg' | relative_url }}" alt="DCoTE Mod Studio icon">
    <div>
      <span class="hero-badge">Windows / macOS / Linux / .NET 9 + Godot 4.8</span>
      <h1>DCoTE Mod Studio</h1>
    </div>
  </div>
  <p class="hero-lead">
    Editor, World Explorer, and <code>dcotemod</code> command-line toolchain for modding <em>Call of Cthulhu: Dark Corners of the Earth</em> (2005). Edit levels in 3D, rewrite scripts, swap textures and sounds, tune difficulty, and export shareable mod packs containing no game files.
  </p>
  <div class="hero-actions">
    <a class="btn btn-primary" href="{{ site.releases_url }}" target="_blank" rel="noopener">Download Latest Release</a>
    <a class="btn btn-secondary" href="{{ '/docs/getting-started.html' | relative_url }}">Getting Started</a>
    <a class="btn btn-secondary" href="{{ '/docs/macos-linux.html' | relative_url }}">macOS &amp; Linux Setup</a>
  </div>
  <div class="hero-shot">
    <img src="{{ '/docs/images/home.png' | relative_url }}" alt="DCoTE Mod Studio main workspace">
  </div>
</div>

## Inside Mod Studio

<div class="shot-grid">
  <figure class="shot-card">
    <img src="{{ '/docs/images/levels.png' | relative_url }}" alt="3D level editor">
    <figcaption>Fly through levels in 3D, edit props, characters, sounds, and collision, or export to glTF.</figcaption>
  </figure>
  <figure class="shot-card">
    <img src="{{ '/docs/images/scripts.png' | relative_url }}" alt="Script editor">
    <figcaption>Decompile and edit level scripts with code completion and safety checks.</figcaption>
  </figure>
  <figure class="shot-card">
    <img src="{{ '/docs/images/models.png' | relative_url }}" alt="3D model viewer">
    <figcaption>Inspect props and characters in 3D alongside textures, voice lines, and spawn data.</figcaption>
  </figure>
  <figure class="shot-card">
    <img src="{{ '/docs/images/difficulty.png' | relative_url }}" alt="Difficulty editor">
    <figcaption>Tune player damage, enemy AI, recoil, and exe settings, then export as a mod pack.</figcaption>
  </figure>
</div>

## Documentation

<div class="card-grid">
  <a class="card" href="{{ '/docs/getting-started.html' | relative_url }}">
    <h3>Getting Started</h3>
    <p>Install Mod Studio, set up a project, test in-game with F5, and export a mod pack.</p>
  </a>
  <a class="card" href="{{ '/docs/macos-linux.html' | relative_url }}">
    <h3>macOS &amp; Linux</h3>
    <p>Run Mod Studio and launch modded games natively via <code>DCotE-Launcher</code> and <code>DCotE-Recomp</code>.</p>
  </a>
  <a class="card" href="{{ '/docs/scripting-tutorial.html' | relative_url }}">
    <h3>Scripting Tutorial</h3>
    <p>Step-by-step walkthrough of decompiling, editing, and compiling level scripts.</p>
  </a>
  <a class="card" href="{{ '/docs/commands.html' | relative_url }}">
    <h3>CLI Reference (<code>dcotemod</code>)</h3>
    <p>Run unpacking, script compilation, asset checks, and packaging from the terminal.</p>
  </a>
</div>
