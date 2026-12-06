extends RefCounted

const ASSETS := [
 {
  "key": "supply",
  "id": "ENV-001",
  "name": "Military supply crate",
  "size": [
   1.2,
   0.8,
   0.8
  ],
  "triangles": 1408,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "cargo",
  "id": "ENV-002",
  "name": "Heavy cargo crate",
  "size": [
   2,
   1.2,
   1.2
  ],
  "triangles": 1996,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "equipment",
  "id": "ENV-003",
  "name": "Equipment case",
  "size": [
   0.8,
   0.5,
   0.6
  ],
  "triangles": 1488,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "fuel",
  "id": "ENV-004",
  "name": "Fuel drum",
  "size": [
   0.6,
   0.9,
   0.6
  ],
  "triangles": 1072,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "chemical",
  "id": "ENV-005",
  "name": "Chemical drum",
  "size": [
   0.6,
   0.9,
   0.6
  ],
  "triangles": 1312,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "utility",
  "id": "ENV-006",
  "name": "Utility drum",
  "size": [
   0.6,
   0.9,
   0.6
  ],
  "triangles": 1284,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "cistern",
  "id": "ENV-007",
  "name": "Fuel storage tank",
  "size": [
   3.5,
   1.8,
   1.5
  ],
  "triangles": 3964,
  "materials": 2,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "straight",
  "id": "ENV-008",
  "name": "Straight",
  "size": [
   1.0,
   0.417,
   0.417
  ],
  "triangles": 912,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "elbow",
  "id": "ENV-008",
  "name": "Elbow",
  "size": [
   0.7085,
   0.417,
   0.7085
  ],
  "triangles": 920,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "tee",
  "id": "ENV-008",
  "name": "Tee",
  "size": [
   1.0,
   0.417,
   0.7085
  ],
  "triangles": 1076,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "flange",
  "id": "ENV-008",
  "name": "Flange",
  "size": [
   0.12,
   0.417,
   0.417
  ],
  "triangles": 720,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "valve",
  "id": "ENV-008",
  "name": "Valve",
  "size": [
   1.0,
   0.61414,
   0.417
  ],
  "triangles": 1304,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "gauge",
  "id": "ENV-008",
  "name": "Gauge",
  "size": [
   1.0,
   0.67727,
   0.417
  ],
  "triangles": 972,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "support",
  "id": "ENV-008",
  "name": "Support",
  "size": [
   0.27,
   0.348,
   0.5
  ],
  "triangles": 332,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "cap",
  "id": "ENV-008",
  "name": "Cap",
  "size": [
   0.111,
   0.417,
   0.417
  ],
  "triangles": 472,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "bulkhead",
  "id": "ENV-009",
  "name": "Reinforced wall",
  "size": [
   4,
   2.5,
   0.4
  ],
  "triangles": 1060,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "bulkhead_vent",
  "id": "ENV-009",
  "name": "Louvred ventilation wall",
  "size": [
   4,
   2.5,
   0.4
  ],
  "triangles": 1860,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "bulkhead_access",
  "id": "ENV-009",
  "name": "Maintenance access wall",
  "size": [
   4,
   2.5,
   0.4
  ],
  "triangles": 1460,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "deck",
  "id": "ENV-010",
  "name": "Industrial floor",
  "size": [
   4,
   0.08,
   4
  ],
  "triangles": 522,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "deck_clean",
  "id": "ENV-010",
  "name": "Clean floor",
  "size": [
   4,
   0.08,
   4
  ],
  "triangles": 522,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "deck_plate",
  "id": "ENV-010",
  "name": "Staggered armour plates",
  "size": [
   4,
   0.08,
   4
  ],
  "triangles": 180,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "deck_hatch",
  "id": "ENV-010",
  "name": "Service hatch",
  "size": [
   4,
   0.08,
   4
  ],
  "triangles": 152,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 },
 {
  "key": "deck_sump",
  "id": "ENV-010",
  "name": "Cross-drain grate",
  "size": [
   4,
   0.08,
   4
  ],
  "triangles": 400,
  "materials": 1,
  "textures": [
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ],
   [
    1024,
    1024
   ]
  ]
 }
]
