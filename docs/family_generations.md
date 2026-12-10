# Family & Generations — first pass
Four specialist modules and a coordinator in scripts/family. The life engine, economy and existing save format remain.
- Genealogy uses stable resident IDs, child indexes, siblings and up to four ancestor generations. Dead parents remain historical records.
- Childhood registers care, guardianship and play. Guardians are living adult relatives first, then a community adult. Guardianship does not replace parentage. Additional care and play require nearby physical residents in gameplay. Young children receive abstract daily supervision; no dedicated childcare building.
- Education assigns a living mentor, basic lessons from age six, trade apprenticeships from twelve to 23, actual meeting tasks, skill growth and graduation history. It does not create a school building or add a teacher profession. Career choices remain in life/goals.gd.
- Household adds mutual courtship criteria and three separate daily encounters after sufficient affinity; union can share a dry home without bypassing rental contracts. Pregnancy takes health, stress, food and individual traits into account; parent ID is retained. Existing cap of 80 births remains.
- Adoption and inheritance record milestones; family profile shows relatives and education. Family dictionaries are serialized by the existing snapshot mechanism.
- This is local village simulation, not a continent simulator. Long demographic stability and FPS need separate tests.
