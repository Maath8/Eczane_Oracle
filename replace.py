import os
import glob

replacements = {
    'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u',
    'Ç': 'C', 'Ğ': 'G', 'İ': 'I', 'Ö': 'O', 'Ş': 'S', 'Ü': 'U'
}

files = glob.glob('C:/Users/moham/OneDrive/Desktop/ileri veri tabani/*.sql')

for filepath in files:
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
    except UnicodeDecodeError:
        with open(filepath, 'r', encoding='mbcs') as f:
            content = f.read()
    
    for tr, en in replacements.items():
        content = content.replace(tr, en)
        
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)
print('Replacement complete.')

