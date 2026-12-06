import csv
import json
import re
from pathlib import Path

# Read the English CSV
csv_path = Path("LocalizationTable_en.csv")
entries = []

with open(csv_path, 'r', encoding='utf-8') as f:
    reader = csv.DictReader(f)
    for row in reader:
        entries.append(row)

print(f"Total entries: {len(entries)}")

# Analyze placeholders pattern
placeholder_pattern = re.compile(r'\{(\w+)\}')

def extract_placeholders(text):
    return list(set(placeholder_pattern.findall(text)))

def determine_type(key, source_text, context):
    """Determine the type/category of the string based on key prefix and content"""
    if key.startswith('ui.'):
        return 'ui'
    elif key.startswith('hud.'):
        return 'hud'
    elif key.startswith('notify.'):
        return 'notification'
    elif key.startswith('subtitle.'):
        return 'subtitle'
    elif key.startswith('interact.'):
        return 'interaction'
    elif key.startswith('radio.'):
        return 'radio'
    elif key.startswith('document.'):
        return 'document'
    elif key.startswith('objective.'):
        return 'objective'
    elif key.startswith('warning.'):
        return 'warning'
    elif key.startswith('flashlight.'):
        return 'flashlight'
    elif key.startswith('door.'):
        return 'door'
    elif key.startswith('power.'):
        return 'power'
    elif key.startswith('loading.'):
        return 'loading'
    elif key.startswith('phase.'):
        return 'phase'
    elif key.startswith('session.'):
        return 'session'
    elif key.startswith('misc.'):
        return 'misc'
    else:
        return 'other'

def determine_context(key, source_text):
    """Determine the context group for the string"""
    if key.startswith('ui.language'):
        return 'language_selection'
    elif key.startswith('ui.settings'):
        return 'settings_menu'
    elif key.startswith('hud.'):
        return 'hud'
    elif key.startswith('notify.power'):
        return 'power_notifications'
    elif key.startswith('notify.breaker'):
        return 'breaker_notifications'
    elif key.startswith('notify.main_lever'):
        return 'lever_notifications'
    elif key.startswith('notify.relay'):
        return 'relay_notifications'
    elif key.startswith('notify.objective'):
        return 'objective_notifications'
    elif key.startswith('notify.radio'):
        return 'radio_notifications'
    elif key.startswith('notify.document'):
        return 'document_notifications'
    elif key.startswith('notify.interaction'):
        return 'interaction_notifications'
    elif key.startswith('notify.flashlight'):
        return 'flashlight_notifications'
    elif key.startswith('notify.generic'):
        return 'generic_notifications'
    elif key.startswith('notify.elevator'):
        return 'elevator_notifications'
    elif key.startswith('notify.door'):
        return 'door_notifications'
    elif key.startswith('notify.pharmacy') or key.startswith('notify.archive') or key.startswith('notify.deep_archive') or key.startswith('notify.backup') or key.startswith('notify.cell') or key.startswith('notify.containment') or key.startswith('notify.signal') or key.startswith('notify.radio.receiver'):
        return 'gameplay_notifications'
    elif key.startswith('subtitle.first_contact'):
        return 'story_first_contact'
    elif key.startswith('subtitle.trace'):
        return 'story_trace'
    elif key.startswith('subtitle.final_words'):
        return 'story_final_words'
    elif key.startswith('subtitle.copy'):
        return 'enemy_copy'
    elif key.startswith('subtitle.crawler'):
        return 'enemy_crawler'
    elif key.startswith('subtitle.warden'):
        return 'enemy_warden'
    elif key.startswith('subtitle.listener'):
        return 'enemy_listener'
    elif key.startswith('interact.door'):
        return 'door_interactions'
    elif key.startswith('interact.breaker'):
        return 'breaker_interactions'
    elif key.startswith('interact.lever'):
        return 'lever_interactions'
    elif key.startswith('interact.radio'):
        return 'radio_interactions'
    elif key.startswith('interact.document'):
        return 'document_interactions'
    elif key.startswith('interact.elevator'):
        return 'elevator_interactions'
    elif key.startswith('interact.terminal'):
        return 'terminal_interactions'
    elif key.startswith('interact.container'):
        return 'container_interactions'
    elif key.startswith('interact.'):
        return 'basic_interactions'
    elif key.startswith('radio.hint'):
        return 'radio_hints'
    elif key.startswith('radio.status'):
        return 'radio_status'
    elif key.startswith('radio.'):
        return 'radio_ui'
    elif key.startswith('document.title'):
        return 'document_titles'
    elif key.startswith('document.date'):
        return 'document_dates'
    elif key.startswith('objective.') and '.text' in key:
        return 'objective_texts'
    elif key.startswith('objective.') and '.hint' in key:
        return 'objective_hints'
    elif key.startswith('objective.category'):
        return 'objective_categories'
    elif key.startswith('warning.copy'):
        return 'enemy_copy_warnings'
    elif key.startswith('warning.crawler'):
        return 'enemy_crawler_warnings'
    elif key.startswith('warning.warden'):
        return 'enemy_warden_warnings'
    elif key.startswith('warning.listener'):
        return 'enemy_listener_warnings'
    elif key.startswith('flashlight.'):
        return 'flashlight_ui'
    elif key.startswith('door.'):
        return 'door_ui'
    elif key.startswith('power.'):
        return 'power_ui'
    elif key.startswith('loading.'):
        return 'loading_screen'
    elif key.startswith('phase.'):
        return 'game_phases'
    elif key.startswith('session.'):
        return 'session_ui'
    elif key.startswith('misc.'):
        return 'misc_ui'
    else:
        return 'other'

def is_dynamic(key, source_text, placeholders):
    """Determine if the string is built dynamically at runtime"""
    # Strings with placeholders are typically dynamic
    if placeholders:
        return True
    # Generic notification templates are dynamic
    if key.startswith('notify.generic'):
        return True
    # Radio static/subtitle lines that are assembled from transmissions
    if key.startswith('radio.first_contact') or key.startswith('radio.trace') or key.startswith('radio.final'):
        return True
    # Subtitle lines that include player names
    if '{player}' in source_text:
        return True
    return False

# Build catalog
catalog = []
for entry in entries:
    key = entry['Key']
    source_text = entry['Source']  # This is empty in the CSV, use English as source
    english_text = entry['English']

    placeholders = extract_placeholders(english_text)
    type_ = determine_type(key, english_text, entry['Context'])
    context = determine_context(key, english_text)
    dynamic = is_dynamic(key, english_text, placeholders)

    notes = []
    if dynamic:
        notes.append("Built at runtime with parameter substitution")
    if placeholders:
        notes.append(f"Placeholders: {', '.join(placeholders)}")
    if key.startswith('subtitle.') and not placeholders:
        notes.append("Static narrative dialogue")
    if key.startswith('radio.') and 'static' in key:
        notes.append("Radio static effect")
    if type_ == 'objective' and '.hint' in key:
        notes.append("Objective hint text")
    if type_ == 'objective' and '.text' in key:
        notes.append("Primary objective text")

    catalog.append({
        "key": key,
        "sourceText": english_text,
        "context": context,
        "type": type_,
        "isDynamic": dynamic,
        "placeholders": placeholders,
        "notes": "; ".join(notes) if notes else ""
    })

# Sort by context, then by key
catalog.sort(key=lambda x: (x['context'], x['key']))

# Output JSON
output_path = Path("translation_catalog.json")
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(catalog, f, ensure_ascii=False, indent=2)

print(f"Catalog written to {output_path} with {len(catalog)} entries")

# Print summary by context
contexts = {}
for item in catalog:
    ctx = item['context']
    contexts[ctx] = contexts.get(ctx, 0) + 1

print("\nEntries by context:")
for ctx, count in sorted(contexts.items()):
    print(f"  {ctx}: {count}")

print("\nDynamic entries:", sum(1 for c in catalog if c['isDynamic']))
print("Static entries:", sum(1 for c in catalog if not c['isDynamic']))
print("Entries with placeholders:", sum(1 for c in catalog if c['placeholders']))