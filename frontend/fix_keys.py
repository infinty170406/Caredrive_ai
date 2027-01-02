import json

def fix_arb(filepath):
    with open(filepath, 'r') as f:
        data = json.load(f)
    
    new_data = {}
    for k, v in data.items():
        if k[0].isdigit():
            new_data['t_' + k] = v
        else:
            new_data[k] = v
            
    with open(filepath, 'w') as f:
        json.dump(new_data, f, indent=2, ensure_ascii=False)

fix_arb('lib/l10n/app_fr.arb')
fix_arb('lib/l10n/app_en.arb')

# fix the dart file
filepath = 'lib/features/vision_test/presentation/screens/screen_calibration_screen.dart'
with open(filepath, 'r') as f:
    content = f.read()
content = content.replace('.50Cm', '.t_50Cm')
with open(filepath, 'w') as f:
    f.write(content)
