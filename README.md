## What is Kosmetic-Github?

<div>
<img src="./assets/Kosmetic_Logo.svg" height="100" align="left"/>

**Kosmetic Github** is a customizable KDE Plasma 6 widget, that allows you to showcase your Github stats in a modern and clean look.
<br>
It automatically adapts to your color theme however you can always change settings in the configuration file.
<div>
<br clear="left">
  
## Examples
<table>
  <tr>
    <td align="center">
      <img src="./assets/Example_1.png" width="100%" alt="Desktop view"><br>
    </td>
    <td align="center">
      <img src="./assets/Example_2.png" width="100%" alt="Panel icon"><br>
  </tr>
  <tr>
    <td align="center">
      <img src="./assets/Example_3.png" width="100%" alt="Desktop appearance settings"><br>
    </td>
    <td align="center">
      <img src="./assets/Example_4.png" width="100%" alt="Panel appearance settings"><br>
      <sub>ㅤ</sub>
      <img src="./assets/Example_5.png" width="100%" alt="Panel appearance settings"><br>
    </td>
  </tr>
</table>

## Installation
1. Download the latest .plasmoid package or clone this repository, then run the following:
 
```bash
# To install widget
kpackagetool6 -t Plasma/Applet -i [path to the widget]
 
# To update existing widget
kpackagetool6 -t Plasma/Applet -u [path to the widget]
```

2. Then right-click your desktop or panel, choose **Add Widgets**, and search for "Kosmetic-Github".

3. Customize to your heart's content 🤩

## Post-install
**Kosmetic-Github** requires an active Personal Access Token to operate:
1. Open [github.com/settings/tokens](https://github.com/settings/tokens) (Settings → Developer settings → Personal access tokens → Tokens (classic)).
2. Click **Generate new token → Generate new token (classic)**.
3. Give it any name and choose an expiration date.
4. No scopes are needed for public data. Add the **`repo`** scope to include private repositories and contributions.
5. Click **Generate token** and copy it.
6. Right-click the widget → **Configure** → **General**, and paste the token into the **'Access token'** field.

## License
This project is licensed under GPL-3.0. See [LICENSE](./LICENSE) for further information.
