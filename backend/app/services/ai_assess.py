import os
import json
import base64


def assess_damage(image_bytes: bytes) -> dict:
    api_key = os.getenv("ANTHROPIC_API_KEY", "")

    if not api_key:
        return _mock_assessment()

    import anthropic

    client = anthropic.Anthropic(api_key=api_key)
    image_b64 = base64.b64encode(image_bytes).decode("utf-8")

    prompt = """You are a marine repair estimator. Analyze this photo of a boat and identify:
1. Type of damage or work needed
2. Severity (minor/moderate/severe)
3. Suggested repair line items

For each line item, provide:
- description
- category (engine/electrical/fiberglass/bottom_paint/rigging/general)
- estimated_labor_hours
- estimated_parts_cost

Return as JSON with this structure:
{
  "damage_type": "string",
  "severity": "minor|moderate|severe",
  "summary": "brief description",
  "suggested_lines": [
    {
      "description": "string",
      "category": "string",
      "labor_hours": number,
      "parts_cost": number
    }
  ]
}

Be specific to marine repair terminology. Return ONLY valid JSON."""

    message = client.messages.create(
        model="claude-sonnet-4-20250514",
        max_tokens=1024,
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "type": "image",
                        "source": {
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": image_b64,
                        },
                    },
                    {
                        "type": "text",
                        "text": prompt,
                    },
                ],
            }
        ],
    )

    response_text = message.content[0].text.strip()
    if response_text.startswith("```"):
        response_text = response_text.split("\n", 1)[1].rsplit("```", 1)[0].strip()

    return json.loads(response_text)


def _mock_assessment() -> dict:
    return {
        "damage_type": "hull_blister",
        "severity": "moderate",
        "summary": "Multiple osmotic blisters detected on hull bottom, approximately 2-3 inch diameter. Gelcoat delamination visible in affected areas.",
        "suggested_lines": [
            {
                "description": "Blister repair - grind, dry, and fill with epoxy",
                "category": "fiberglass",
                "labor_hours": 6.0,
                "parts_cost": 150.0,
            },
            {
                "description": "Barrier coat application (2 coats)",
                "category": "fiberglass",
                "labor_hours": 3.0,
                "parts_cost": 200.0,
            },
            {
                "description": "Bottom paint - antifouling (2 coats)",
                "category": "bottom_paint",
                "labor_hours": 2.5,
                "parts_cost": 175.0,
            },
        ],
    }
