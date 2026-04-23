#!/usr/bin/env python3

import json
from pathlib import Path

COUNT = 120
OUT_DIR = Path("src/main/resources/workflows")
OUT_DIR.mkdir(parents=True, exist_ok=True)

workflow_template = {
    "version": "1.0",
    "specVersion": "0.8",
    "start": "HandleOrder",
    "functions": [
        {
            "name": "passThrough",
            "type": "custom",
            "operation": "service:java:org.acme.OrderFunctions::passThrough"
        }
    ],
    "states": [
        {
            "name": "HandleOrder",
            "type": "operation",
            "actions": [
                {
                    "functionRef": {
                        "refName": "passThrough",
                        "arguments": {
                            "orderId": "${.orderId}",
                            "customerId": "${.customerId}",
                            "amount": "${.amount}"
                        }
                    }
                }
            ],
            "end": True
        }
    ]
}

for i in range(1, COUNT + 1):
    wid = f"fanin{i:03d}"
    wf = dict(workflow_template)
    wf["id"] = wid
    wf["name"] = wid

    out_file = OUT_DIR / f"{wid}.sw.json"
    with out_file.open("w", encoding="utf-8") as f:
        json.dump(wf, f, indent=2)
        f.write("\n")

print(f"Generated {COUNT} workflows in {OUT_DIR}")
