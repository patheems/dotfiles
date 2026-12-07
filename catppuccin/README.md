# Catppuccin theme

This folder contains files related to Catppuccin theming.
For these applications it is not possible to set the theme via Ansible

## CotEditor

1. Open the app and go to **Settings** > **Appearance**.
2. Click the **More options button** (⋯) and select **Import...**.
3. Select the file from the coteditor folder ("catppuccin-macchiato.cottheme").

_source: (<https://github.com/catppuccin/coteditor>)_

## LibreOffice

Theme: **Macchiato / Mauve** (files in the [libreoffice](./libreoffice) folder).

1. Copy `catppuccin-macchiato-mauve.soc` to the LibreOffice config folder:
   - macOS: `$HOME/Library/Application Support/LibreOffice/*/user/config/`
2. Open LibreOffice, go to **Tools → Options → LibreOffice → Appearance** and
   toggle **Enable application theming** so the theming settings file gets
   generated, then fully quit LibreOffice.
3. Optional (application colors): back up
   `registrymodifications.xcu` in the same `user/` folder, then insert the
   contents of `catppuccin-macchiato-mauve.xcu` between the last two lines of
   that file (before the closing `</oor:items>`).

_source: (<https://github.com/catppuccin/libreoffice>)_

## Raycast

**Macchiato theme**
[manual apply via this link](https://themes.ray.so/?version=1&name=Catppuccin%20Macchiato&colors=%2324273a,%2324273a,%23cad3f5,%236e738d,%238087a2,%23ed8796,%23f5a97f,%23eed49f,%23a6da95,%238aadf4,%23b7bdf8,%23c6a0f6&appearance=dark)

_source: (<https://github.com/catppuccin/raycast>)_
