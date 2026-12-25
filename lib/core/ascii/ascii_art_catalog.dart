/// Handcrafted, pure 7-bit ASCII art catalog for NNO-LifeHub.
/// Pure 7-bit ASCII ensures 100% uniform glyph width and crisp alignment
/// across all Android devices and monospace fonts.
class AsciiArtCatalog {
  /// Readable, aesthetic Matrix splash banner for NNO-LifeHub.
  static const String appBanner = r"""
  ##   ##  ##   ##   #####
  ###  ##  ###  ##  ##   ##
  #### ##  #### ##  ##   ##
  ## ####  ## ####  ##   ##
  ##  ###  ##  ###  ##   ##
  ##   ##  ##   ##   #####
====[   L I F E H U B   ]====""";

  static const String compactLogo = '[ NNO // LIFEHUB ]';

  /// Cutout-style ASCII art presets for Wishlist, Goal Planner & Notes.
  static const Map<String, AsciiCutoutPreset> presets = <String, AsciiCutoutPreset>{
    'laptop': AsciiCutoutPreset(
      id: 'laptop',
      label: 'LAPTOP',
      tag: 'TECH',
      art: r"""
       ._________________________.
       | .---------------------. |
       | | >_ NNO-OS TERMINAL  | |
       | |   [###########---]  | |
       | |   BUILD :: READY    | |
       | |                     | |
       | '---------------------' |
       |_________________________|
      / [::] [::] [::] [::] [::]  \
     / [___][___][___][___][___]   \
    /_________[_________]___________\
    '==============================='""",
    ),
    'phone': AsciiCutoutPreset(
      id: 'phone',
      label: 'SMARTPHONE',
      tag: 'MOBILE',
      art: r"""
          .-------------.
          |  ---   (o)  |
          | .---------. |
          | |  14:19  | |
          | | [NNO-OS]| |
          | | ####### | |
          | | :: :: : | |
          | | :: :: : | |
          | '---------' |
          |     [=]     |
          '-------------'""",
    ),
    'pc_rig': AsciiCutoutPreset(
      id: 'pc_rig',
      label: 'PC RIG',
      tag: 'BUILD',
      art: r"""
     .-----------------.   .-------.
     | .-------------. |   | [===] |
     | | // MATRIX   | |   | ( * ) |
     | | 60 FPS [OK] | |   | ( * ) |
     | | >_ READY    | |   |  :::  |
     | '-------------' |   |  :::  |
     '-------|||-------'   | [o] = |
        =====|||=====      '-------'""",
    ),
    'audio': AsciiCutoutPreset(
      id: 'audio',
      label: 'HEADPHONES',
      tag: 'AUDIO',
      art: r"""
           .-------------.
         .'  .---------.  '.
        /  .'           '.  \
       |  /               \  |
      .##|                 |##.
      ####|               |####
      ####|               |####
      '##/                 \##'
        '                   '""",
    ),
    'camera': AsciiCutoutPreset(
      id: 'camera',
      label: 'CAMERA',
      tag: 'OPTICS',
      art: r"""
          .------.   ___
      .---'      '---'--'--.
      | [o]    .---.    == |
      |      .' ___ '.     |
      |     |  /###\  |    |
      |     |  \###/  |    |
      |      '._____.'     |
      '--------------------'""",
    ),
    'watch': AsciiCutoutPreset(
      id: 'watch',
      label: 'WATCH',
      tag: 'GEAR',
      art: r"""
             .-------.
             |=======|
           .-'-------'-.
          |  .-------.  |
          |  | 14:19 |  |]
          |  | [NNO] |  |
          |  '-------'  |
           '-.-------.-'
             |=======|
             '-------'""",
    ),
    'bike': AsciiCutoutPreset(
      id: 'bike',
      label: 'RIDE / MOTO',
      tag: 'TRANSIT',
      art: r"""
                 __o
               _`\<,_
        .---. (_)/ (_) .---.
       /  o  \________/  o  \
       \  |  /        \  |  /
        '---'          '---'""",
    ),
    'sneakers': AsciiCutoutPreset(
      id: 'sneakers',
      label: 'SNEAKERS',
      tag: 'STYLE',
      art: r"""
          .----.
          |    |__
          |     __\___
          |    [//===='---.
          |_______________|
          '===[=======]==='""",
    ),
    'travel': AsciiCutoutPreset(
      id: 'travel',
      label: 'TRAVEL',
      tag: 'TRIP',
      art: r"""
                __|__
         --@--@--(_)--@--@--
             /         \
       .----'-----------'----.
       |  DEST // NEXT TRIP  |
       '---------------------'""",
    ),
    'console': AsciiCutoutPreset(
      id: 'console',
      label: 'CONSOLE',
      tag: 'GAME',
      art: r"""
       .-----------------------.
      /    _              (Y)   \
     |   _| |_    [=]  (X)   (B) |
     |  |_   _|           (A)    |
     |    |_|   .--. .--.        |
      \        /    '    \      /
       '------'           '----'""",
    ),
    'keyboard': AsciiCutoutPreset(
      id: 'keyboard',
      label: 'KEYBOARD',
      tag: 'DESK',
      art: r"""
     .-----------------------------.
     | [ESC][1][2][3][4][5][6][BS] |
     | [TAB][Q][W][E][R][T][Y][\\] |
     | [CAP][A][S][D][F][G][H][EN] |
     | [SHF][Z][X][C][V][B][N][SH] |
     | [CT][AL][=========][AL][CT] |
     '-----------------------------'""",
    ),
    'vault': AsciiCutoutPreset(
      id: 'vault',
      label: 'EMERGENCY FUND',
      tag: 'VAULT',
      art: r"""
       .-----------------------.
       |  ===================  |
       |  |    .-===-.      |  |
       |  |   /  PHP  \     |  |
       |  |  |  [ # ]  |==  |  |
       |  |   \_______/     |  |
       |  ===================  |
       '-----------------------'""",
    ),
  };

  static AsciiCutoutPreset byId(String id) {
    return presets[id] ?? presets['laptop']!;
  }
}

class AsciiCutoutPreset {
  const AsciiCutoutPreset({
    required this.id,
    required this.label,
    required this.tag,
    required this.art,
  });

  final String id;
  final String label;
  final String tag;
  final String art;
}
