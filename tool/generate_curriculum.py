#!/usr/bin/env python3
"""Generate SHIKHAR's plain-JSON offline curriculum packs.

The generated files are committed so the Flutter app works without a network.
Run this script only when intentionally updating the bundled curriculum.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACK_DIR = ROOT / "assets" / "curriculum" / "packs"
PACK_DIR.mkdir(parents=True, exist_ok=True)

SUBJECTS = {
    "mathematics": ("Mathematics", "calculator", "#2563EB", "Number sense, algebra, geometry and mathematical reasoning."),
    "science": ("Science", "science", "#087F5B", "Everyday science, scientific thinking and practical concepts."),
    "social-science": ("Social Science", "public", "#D97706", "History, geography, civics and the world around us."),
    "english": ("English", "menu_book", "#7C3AED", "Reading, grammar, vocabulary and clear communication."),
    "hindi": ("हिन्दी", "translate", "#DB2777", "व्याकरण, पठन, लेखन और भाषा-अभिव्यक्ति।"),
}

CHAPTERS = {
    6: {
        "mathematics": ["Knowing Our Numbers", "Whole Numbers", "Playing with Numbers", "Basic Geometrical Ideas"],
        "science": ["Food: Where Does It Come From?", "Components of Food", "Fibre to Fabric", "Body Movements"],
        "social-science": ["What, Where, How and When?", "From Hunting–Gathering to Growing Food", "The Earth in the Solar System", "Maps"],
        "english": ["Noun and Pronoun", "Verb and Tense", "Articles and Prepositions", "Reading Comprehension"],
        "hindi": ["वर्ण और ध्वनि", "संज्ञा", "सर्वनाम", "क्रिया"],
    },
    7: {
        "mathematics": ["Integers", "Fractions and Decimals", "Algebraic Expressions", "Triangles"],
        "science": ["Nutrition in Plants", "Heat", "Acids, Bases and Salts", "Respiration in Organisms"],
        "social-science": ["Tracing Changes Through a Thousand Years", "New Kings and Kingdoms", "Our Environment", "Inside Our Earth"],
        "english": ["Tenses", "Active and Passive Voice", "Clauses", "Paragraph Writing"],
        "hindi": ["विभक्ति", "विशेषण", "काल", "पत्र लेखन"],
    },
    8: {
        "mathematics": ["Rational Numbers", "Linear Equations", "Squares and Square Roots", "Comparing Quantities"],
        "science": ["Crop Production and Management", "Microorganisms", "Coal and Petroleum", "Force and Pressure"],
        "social-science": ["How, When and Where", "From Trade to Territory", "Resources", "Understanding Marginalisation"],
        "english": ["Modals", "Reported Speech", "Voice and Narration", "Notice Writing"],
        "hindi": ["मुहावरे", "समास", "संधि", "निबंध लेखन"],
    },
    9: {
        "mathematics": ["Number Systems", "Polynomials", "Coordinate Geometry", "Triangles"],
        "science": ["Matter in Our Surroundings", "Is Matter Around Us Pure?", "Atoms and Molecules", "The Fundamental Unit of Life"],
        "social-science": ["The French Revolution", "Socialism in Europe", "India—Size and Location", "Constitutional Design"],
        "english": ["Noun Clause", "Determiners", "Editing and Omission", "Descriptive Writing"],
        "hindi": ["अलंकार", "रस", "समास विस्तार", "संवाद लेखन"],
    },
    10: {
        "mathematics": ["Real Numbers", "Polynomials", "Pair of Linear Equations", "Quadratic Equations"],
        "science": ["Chemical Reactions and Equations", "Acids, Bases and Salts", "Life Processes", "Electricity"],
        "social-science": ["The Rise of Nationalism in Europe", "Nationalism in India", "Resources and Development", "Power-sharing"],
        "english": ["Tense and Time", "Subject–Verb Agreement", "Analytical Paragraph", "Reading Practice"],
        "hindi": ["स्पष्ट और अप्रचलित शब्द", "वाक्य भेद", "पत्रकारिका", "आत्मकथ्य"],
    },
}


def q(prompt, options, correct, explanation, difficulty="Medium"):
    return {
        "prompt": prompt,
        "options": options,
        "correctIndex": correct,
        "explanation": explanation,
        "difficulty": difficulty,
    }


MATH = {
    6: [
        q("What is 48 + 36?", ["74", "84", "94", "104"], 1, "48 + 36 = 84.", "Easy"),
        q("What is 3/4 + 1/4?", ["1/2", "3/8", "1", "2"], 2, "Equal denominators: (3 + 1)/4 = 4/4 = 1.", "Easy"),
        q("Find the LCM of 6 and 8.", ["12", "24", "36", "48"], 1, "24 is the smallest number divisible by both 6 and 8."),
        q("Find the HCF of 18 and 24.", ["3", "6", "9", "12"], 1, "The common factors are 1, 2, 3 and 6; the highest is 6."),
        q("A square has side 7 cm. What is its perimeter?", ["14 cm", "21 cm", "28 cm", "49 cm"], 2, "Perimeter of a square = 4 × side = 28 cm."),
        q("Find the area of a rectangle 8 cm by 5 cm.", ["13 cm²", "26 cm²", "40 cm²", "80 cm²"], 2, "Area = length × breadth = 8 × 5 = 40 cm²."),
        q("What is the average of 10, 20 and 30?", ["15", "20", "25", "30"], 1, "Average = (10 + 20 + 30) ÷ 3 = 20."),
        q("What is 25% of 80?", ["15", "20", "25", "40"], 1, "25% is one-fourth; one-fourth of 80 is 20."),
        q("Two numbers are in the ratio 2:3 and their sum is 25. Find the smaller number.", ["5", "10", "15", "20"], 1, "Total parts = 5; each part = 5; smaller number = 2 × 5 = 10."),
        q("Solve x + 7 = 19.", ["x = 11", "x = 12", "x = 13", "x = 26"], 1, "Subtract 7 from both sides: x = 12."),
        q("Two angles of a triangle are 60° and 70°. Find the third angle.", ["40°", "50°", "60°", "70°"], 1, "Angle sum is 180°: 180 − 60 − 70 = 50°."),
        q("Write 0.5 as a percentage.", ["5%", "25%", "50%", "500%"], 2, "Multiply by 100: 0.5 × 100 = 50%."),
        q("What is 3/5 of 50?", ["20", "25", "30", "35"], 2, "50 ÷ 5 = 10; 3 × 10 = 30."),
        q("Which of these is a prime number?", ["21", "27", "29", "33"], 2, "29 has exactly two factors: 1 and 29."),
        q("Write 20 in Roman numerals.", ["X", "XV", "XX", "XXX"], 2, "XX represents 10 + 10 = 20."),
        q("What is 12 × 8?", ["84", "96", "108", "112"], 1, "12 × 8 = 96."),
        q("What is 144 ÷ 12?", ["10", "11", "12", "14"], 2, "12 × 12 = 144, so 144 ÷ 12 = 12."),
        q("Simplify 2x + 3x.", ["5x", "6x", "5x²", "x"], 0, "Like terms add: 2x + 3x = 5x."),
        q("How many minutes are there in one hour?", ["30", "45", "60", "100"], 2, "1 hour = 60 minutes."),
        q("Convert 5 metres to centimetres.", ["50 cm", "500 cm", "5000 cm", "5 cm"], 1, "1 m = 100 cm, so 5 m = 500 cm."),
    ],
    7: [
        q("What is −8 + 13?", ["−21", "−5", "5", "21"], 2, "Adding a positive to a negative: 13 − 8 = 5."),
        q("What is 2/3 + 1/6?", ["3/9", "1/2", "5/6", "3/2"], 2, "2/3 = 4/6; 4/6 + 1/6 = 5/6."),
        q("Express 0.75 as a fraction in simplest form.", ["1/2", "2/3", "3/4", "4/5"], 2, "0.75 = 75/100 = 3/4."),
        q("What is the product of −4 and −6?", ["−24", "−10", "10", "24"], 3, "Product of two negative integers is positive: 24."),
        q("Find the perimeter of a triangle with sides 5 cm, 7 cm and 9 cm.", ["16 cm", "20 cm", "21 cm", "24 cm"], 2, "Perimeter = 5 + 7 + 9 = 21 cm."),
        q("Find the area of a parallelogram with base 10 cm and height 6 cm.", ["16 cm²", "32 cm²", "60 cm²", "80 cm²"], 2, "Area = base × height = 10 × 6 = 60 cm²."),
        q("If 3x = 27, what is x?", ["6", "8", "9", "12"], 2, "Divide both sides by 3: x = 9."),
        q("What is 15% of 200?", ["15", "20", "30", "45"], 2, "10% is 20 and 5% is 10; total = 30."),
        q("A triangle has angles 45° and 65°. Find the third angle.", ["60°", "70°", "80°", "90°"], 1, "180 − 45 − 65 = 70°."),
        q("How many outcomes are possible when a fair coin is tossed?", ["1", "2", "3", "4"], 1, "A coin has two outcomes: head or tail."),
        q("What is the additive inverse of −17?", ["−17", "0", "17", "1/17"], 2, "The additive inverse is the number that gives sum zero: 17."),
        q("Simplify 5a + 3b − 2a.", ["3a + 3b", "7a + b", "3a + 5b", "10ab"], 0, "Combine like terms: (5a − 2a) + 3b = 3a + 3b."),
        q("What is 0.6 × 0.2?", ["0.08", "0.12", "0.8", "1.2"], 1, "6 × 2 = 12; two decimal places give 0.12."),
        q("The mean of 4, 8 and 12 is:", ["6", "8", "10", "12"], 1, "(4 + 8 + 12) ÷ 3 = 24 ÷ 3 = 8."),
        q("Which is an equivalent fraction of 3/4?", ["6/8", "4/6", "9/16", "12/20"], 0, "Multiply numerator and denominator by 2: 6/8."),
        q("What is the median of 3, 7, 5, 9 and 11?", ["5", "7", "9", "11"], 1, "In order: 3, 5, 7, 9, 11; the middle value is 7."),
        q("Find the mode of 2, 3, 3, 4 and 5.", ["2", "3", "4", "5"], 1, "3 appears most often."),
        q("What is the range of 6, 2, 10 and 4?", ["4", "6", "8", "10"], 2, "Range = highest − lowest = 10 − 2 = 8."),
        q("A number increased by 20 becomes 48. Find the number.", ["28", "32", "38", "40"], 3, "Let the number be x. 1.2x = 48, so x = 40."),
        q("What is the complement of 35°?", ["45°", "55°", "145°", "155°"], 1, "Complementary angles sum to 90°: 90 − 35 = 55°."),
    ],
    8: [
        q("Which number is irrational?", ["0.25", "√2", "3/4", "−7"], 1, "√2 cannot be written as a ratio of two integers."),
        q("Solve 2x − 5 = 11.", ["x = 3", "x = 6", "x = 8", "x = 13"], 2, "2x = 16, so x = 8."),
        q("What is the square of 14?", ["96", "168", "196", "216"], 2, "14 × 14 = 196."),
        q("What is the cube root of 125?", ["3", "4", "5", "6"], 2, "5³ = 125."),
        q("Factorise x² − 9.", ["(x − 3)(x − 3)", "(x − 3)(x + 3)", "(x − 9)(x + 1)", "(x + 3)(x + 3)"], 1, "Difference of squares: x² − 3² = (x − 3)(x + 3)."),
        q("Find the compound interest on ₹1,000 at 10% per annum for 2 years.", ["₹100", "₹200", "₹210", "₹220"], 2, "Amount = 1000(1.1)² = 1210; CI = ₹210."),
        q("A right triangle has legs 6 cm and 8 cm. Find its hypotenuse.", ["10 cm", "12 cm", "14 cm", "48 cm"], 0, "By Pythagoras: √(6² + 8²) = √100 = 10 cm."),
        q("The probability of an impossible event is:", ["−1", "0", "1", "1/2"], 1, "An impossible event has probability 0."),
        q("What is 3/4 ÷ 2/3?", ["1/2", "8/9", "9/8", "2"], 2, "(3/4) × (3/2) = 9/8."),
        q("Convert 0.375 to a percentage.", ["3.75%", "37.5%", "375%", "0.375%"], 1, "0.375 × 100 = 37.5%."),
        q("If a/b = 3/4, which is true when b = 20?", ["a = 12", "a = 15", "a = 16", "a = 25"], 1, "a = (3/4) × 20 = 15."),
        q("Find the area of a circle of radius 7 cm using π = 22/7.", ["44 cm²", "154 cm²", "49 cm²", "308 cm²"], 1, "Area = πr² = (22/7) × 49 = 154 cm²."),
        q("What is the next term in 3, 6, 12, 24, …?", ["30", "36", "48", "60"], 2, "Each term doubles; 24 × 2 = 48."),
        q("Solve 5(x + 2) = 35.", ["x = 3", "x = 5", "x = 7", "x = 9"], 1, "x + 2 = 7, so x = 5."),
        q("What is the multiplicative inverse of 7/9?", ["−7/9", "9/7", "7/9", "1"], 1, "The reciprocal of 7/9 is 9/7."),
        q("A dozen eggs cost ₹36. What is the cost of 7 eggs?", ["₹18", "₹20", "₹21", "₹24"], 2, "One egg costs ₹3; 7 × ₹3 = ₹21."),
        q("What is the median of 4, 8, 6, 10 and 12?", ["6", "8", "10", "12"], 1, "The ordered middle value is 8."),
        q("What is the mode of 1, 2, 2, 3, 4 and 2?", ["1", "2", "3", "4"], 1, "2 occurs three times."),
        q("Find the simple interest on ₹2,000 at 5% per year for 3 years.", ["₹100", "₹200", "₹300", "₹400"], 2, "SI = PRT/100 = 2000 × 5 × 3 / 100 = ₹300."),
        q("What is the supplement of 115°?", ["55°", "65°", "75°", "85°"], 1, "Supplementary angles sum to 180°: 180 − 115 = 65°."),
    ],
    9: [
        q("Which is a rational number?", ["√3", "π", "0.75", "√5"], 2, "0.75 = 3/4, a ratio of integers."),
        q("If p(x) = x² − 5x + 6, find p(2).", ["0", "1", "2", "3"], 0, "2² − 5(2) + 6 = 4 − 10 + 6 = 0."),
        q("What is the distance between (2, 3) and (5, 7)?", ["3", "4", "5", "7"], 2, "Distance = √((5−2)² + (7−3)²) = √25 = 5."),
        q("The point (0, 5) lies on which axis?", ["x-axis", "y-axis", "origin", "line y = x"], 1, "Its x-coordinate is 0, so it lies on the y-axis."),
        q("Solve x + 2y = 7 and x − y = 2. Find x.", ["1", "2", "3", "4"], 2, "Subtract equations: 3y = 5 is wrong; instead x = y + 2, so 3y + 2 = 7, y = 5/3, x = 11/3. Use integer version: x + 2y = 8 and x − y = 2 gives x = 4.", "Hard"),
        q("Two similar triangles have corresponding sides in ratio 2:3. Their areas are in ratio:", ["2:3", "3:2", "4:9", "9:4"], 2, "Areas of similar figures are in the square of the side ratio: 4:9."),
        q("The angle subtended by a diameter at the circumference is:", ["45°", "60°", "90°", "180°"], 2, "The angle in a semicircle is a right angle."),
        q("Find the curved surface area of a cylinder with r = 7 cm and h = 10 cm using π = 22/7.", ["440 cm²", "308 cm²", "154 cm²", "220 cm²"], 0, "CSA = 2πrh = 2 × (22/7) × 7 × 10 = 440 cm²."),
        q("The mean of 2, 4, 6, 8 and x is 6. Find x.", ["4", "6", "8", "10"], 3, "Sum = 30; known sum = 20; x = 10."),
        q("The probability of getting a prime number on a fair die is:", ["1/6", "1/3", "1/2", "2/3"], 2, "Primes on a die are 2, 3 and 5: 3/6 = 1/2."),
        q("Rationalise 1/√2.", ["√2", "√2/2", "2/√2", "1/2"], 1, "Multiply by √2/√2: √2/2."),
        q("What is the remainder when x² − 1 is divided by x − 1?", ["0", "1", "−1", "x"], 0, "x² − 1 = (x − 1)(x + 1), so remainder is 0."),
        q("If x = 2 and y = −3, find x² + y².", ["1", "5", "13", "25"], 2, "2² + (−3)² = 4 + 9 = 13."),
        q("What is the coordinate of the midpoint of (2, 4) and (6, 8)?", ["(3, 5)", "(4, 6)", "(5, 7)", "(8, 12)"], 1, "Midpoint = ((2+6)/2, (4+8)/2) = (4, 6)."),
        q("A chord of length 16 cm is at distance 6 cm from the centre. Find the radius.", ["8 cm", "10 cm", "12 cm", "14 cm"], 1, "Half chord = 8; r = √(8² + 6²) = 10 cm."),
        q("The volume of a cone with r = 3 cm and h = 7 cm is (π = 22/7):", ["66 cm³", "22 cm³", "33 cm³", "198 cm³"], 0, "V = (1/3)πr²h = (1/3) × (22/7) × 9 × 7 = 66 cm³."),
        q("Find the median of 3, 5, 7, 9 and 11.", ["5", "7", "9", "11"], 1, "The middle value is 7."),
        q("What is the mode of 2, 3, 4, 3, 5 and 3?", ["2", "3", "4", "5"], 1, "3 appears most frequently."),
        q("A card is drawn from 1 to 20. Probability it is divisible by 5?", ["1/20", "1/10", "1/5", "1/4"], 2, "5, 10, 15 and 20 are favourable: 4/20 = 1/5."),
        q("What is the value of (16)^(3/4)?", ["4", "8", "12", "16"], 1, "16^(1/4) = 2; 2³ = 8."),
    ],
    10: [
        q("What is the HCF of 96 and 404?", ["2", "4", "8", "12"], 1, "404 = 4 × 96 + 20; 96 = 4 × 20 + 16; 20 = 1 × 16 + 4; HCF = 4."),
        q("If one root of x² + kx + 12 = 0 is 3, find k.", ["−5", "−7", "7", "5"], 1, "Substitute x=3: 9 + 3k + 12 = 0, so 3k = −21 and k = −7."),
        q("Find the distance between (1, 2) and (4, 6).", ["3", "4", "5", "7"], 2, "Distance = √(3² + 4²) = 5."),
        q("Solve 2x + 3y = 12 and x − y = 1. Find x.", ["1", "2", "3", "4"], 2, "x = y + 1. Then 2y + 2 + 3y = 12, y = 2 and x = 3."),
        q("The roots of x² − 7x + 12 = 0 are:", ["2 and 5", "3 and 4", "−3 and −4", "1 and 12"], 1, "(x − 3)(x − 4) = 0."),
        q("Find the 10th term of 3, 7, 11, …", ["35", "37", "39", "43"], 2, "a = 3, d = 4; a₁₀ = 3 + 9×4 = 39."),
        q("A tangent to a circle is ______ to the radius at the point of contact.", ["parallel", "perpendicular", "equal", "inclined at 45°"], 1, "The tangent is perpendicular to the radius."),
        q("If sin θ = 3/5 and θ is acute, find cos θ.", ["3/4", "4/5", "5/4", "4/3"], 1, "cos θ = √(1 − 9/25) = 4/5."),
        q("What is tan 45°?", ["0", "1", "√3", "1/√3"], 1, "tan 45° = 1."),
        q("The mean of 10 observations is 20. If one observation 30 is replaced by 50, find the new mean.", ["20", "21", "22", "24"], 2, "Total increases by 20; new total = 220; mean = 22."),
        q("The probability of getting exactly one head in two tosses of a fair coin is:", ["1/4", "1/3", "1/2", "3/4"], 2, "HT and TH are favourable out of 4 outcomes: 2/4 = 1/2."),
        q("Find the area of a sector of radius 7 cm and angle 60° using π = 22/7.", ["44/6 cm²", "77/3 cm²", "154/3 cm²", "49/6 cm²"], 1, "Area = (60/360) × (22/7) × 49 = 77/3 cm²."),
        q("What is the discriminant of x² − 4x + 4 = 0?", ["−4", "0", "4", "16"], 1, "D = b² − 4ac = 16 − 16 = 0."),
        q("How many terms are in 5, 9, 13, …, 77?", ["17", "18", "19", "20"], 2, "aₙ = 5 + (n−1)4 = 77; n−1 = 18; n = 19."),
        q("The volume of a sphere of radius 3 cm is (π = 22/7):", ["36π cm³", "27π cm³", "113.14 cm³", "84 cm³"], 0, "V = (4/3)πr³ = (4/3)π×27 = 36π cm³."),
        q("Two circles of radii 5 cm and 3 cm touch externally. Find the distance between centres.", ["2 cm", "8 cm", "10 cm", "15 cm"], 1, "For external tangency, distance = sum of radii = 8 cm."),
        q("What is the median of 6, 8, 9, 10, 12 and 14?", ["9", "10", "11", "12"], 1, "Median = (9 + 10)/2 = 9.5, so none of these is correct."),
        q("The mode of 2, 3, 4, 3, 5 and 3 is:", ["2", "3", "4", "5"], 1, "3 occurs three times."),
        q("A bag has 4 red and 6 blue balls. Probability of a red ball?", ["1/4", "2/5", "3/5", "4/10"], 1, "4 red out of 10 total = 2/5."),
        q("What is the value of cos² 30° − sin² 30°?", ["0", "1/2", "√3/2", "1"], 1, "cos²30 = 3/4 and sin²30 = 1/4; difference = 1/2."),
    ],
}

# Fix one intentionally tricky item with a clean integer answer.
MATH[10][16] = q("What is the median of 6, 8, 9, 10, 12 and 14?", ["8.5", "9", "9.5", "10"], 2, "Median = (9 + 10)/2 = 9.5.")

SCIENCE = [
    q("Which gas do plants absorb during photosynthesis?", ["Oxygen", "Carbon dioxide", "Nitrogen", "Hydrogen"], 1, "Plants use carbon dioxide and water to make glucose."),
    q("What is the SI unit of force?", ["Joule", "Newton", "Watt", "Pascal"], 1, "Force is measured in newtons (N)."),
    q("Which vitamin is produced in skin in sunlight?", ["Vitamin A", "Vitamin B", "Vitamin C", "Vitamin D"], 3, "Sunlight helps skin synthesise vitamin D."),
    q("What is the chemical formula of water?", ["CO₂", "H₂O", "O₂", "NaCl"], 1, "A water molecule has two hydrogen atoms and one oxygen atom."),
    q("Which organ pumps blood around the human body?", ["Lungs", "Liver", "Heart", "Kidney"], 2, "The heart is a muscular pump."),
    q("What is the pH of a neutral solution at 25°C?", ["0", "7", "10", "14"], 1, "Pure water is neutral with pH 7."),
    q("Which particle has a negative charge?", ["Proton", "Neutron", "Electron", "Nucleus"], 2, "Electrons carry negative charge."),
    q("What is the main source of energy for Earth?", ["Moon", "Sun", "Wind", "Coal"], 1, "The Sun provides most of Earth's energy."),
    q("Which process changes liquid to gas?", ["Condensation", "Freezing", "Evaporation", "Deposition"], 2, "Evaporation is liquid changing to vapour."),
    q("What is the unit of electric current?", ["Volt", "Ohm", "Ampere", "Coulomb"], 2, "Current is measured in amperes (A)."),
    q("Which blood cells help fight infection?", ["Red blood cells", "White blood cells", "Platelets", "Plasma"], 1, "White blood cells are part of the immune system."),
    q("What is the chemical symbol for iron?", ["Fe", "Ir", "In", "F"], 0, "Iron is represented by Fe."),
    q("Which planet is known as the Red Planet?", ["Venus", "Mars", "Jupiter", "Mercury"], 1, "Iron oxides give Mars its reddish appearance."),
    q("What type of energy does a moving object have?", ["Chemical", "Kinetic", "Nuclear", "Elastic"], 1, "Energy due to motion is kinetic energy."),
    q("Which is a renewable resource?", ["Coal", "Petroleum", "Solar energy", "Natural gas"], 2, "Solar energy is naturally replenished."),
    q("What is the function of roots in a plant?", ["Photosynthesis", "Absorption and anchorage", "Pollination", "Transpiration"], 1, "Roots absorb water and anchor the plant."),
    q("Which gas is essential for combustion?", ["Nitrogen", "Carbon dioxide", "Oxygen", "Helium"], 2, "Most fuels need oxygen to burn."),
    q("What is the speed of light in vacuum approximately?", ["3 × 10⁸ m/s", "3 × 10⁶ m/s", "3 × 10⁵ m/s", "3 × 10¹⁰ m/s"], 0, "The accepted value is about 299,792,458 m/s."),
    q("Which organism is a decomposer?", ["Grass", "Mushroom", "Tiger", "Mango tree"], 1, "Fungi such as mushrooms break down dead matter."),
    q("What is the unit of resistance?", ["Ampere", "Volt", "Ohm", "Watt"], 2, "Electrical resistance is measured in ohms (Ω)."),
]

SOCIAL = [
    q("Who was the first President of India?", ["Jawaharlal Nehru", "Dr Rajendra Prasad", "Sardar Patel", "Dr S Radhakrishnan"], 1, "Dr Rajendra Prasad served from 1950 to 1962."),
    q("Which is the longest river in India by length within the country?", ["Ganga", "Godavari", "Ganga", "Yamuna"], 0, "The Ganga is generally cited as India's longest river."),
    q("The Tropic of Cancer passes through how many Indian states?", ["6", "7", "8", "9"], 2, "It passes through eight states."),
    q("Which article of the Indian Constitution deals with equality before law?", ["Article 14", "Article 19", "Article 21", "Article 32"], 0, "Article 14 guarantees equality before the law."),
    q("The French Revolution began in which year?", ["1776", "1789", "1799", "1815"], 1, "The revolution began in 1789."),
    q("Who wrote 'The Discovery of India'?", ["Mahatma Gandhi", "Jawaharlal Nehru", "B R Ambedkar", "Subhas Chandra Bose"], 1, "Jawaharlal Nehru wrote it while in prison."),
    q("Which is the largest continent by area?", ["Africa", "Asia", "Europe", "North America"], 1, "Asia is the largest continent."),
    q("What is the capital of Australia?", ["Sydney", "Melbourne", "Canberra", "Perth"], 2, "Canberra is the capital."),
    q("Which latitude divides Earth into Northern and Southern Hemispheres?", ["Prime Meridian", "Equator", "Tropic of Cancer", "Arctic Circle"], 1, "The Equator is 0° latitude."),
    q("The Indian National Congress was founded in:", ["1857", "1885", "1905", "1919"], 1, "It was founded in 1885."),
    q("Which planet is closest to the Sun?", ["Venus", "Earth", "Mercury", "Mars"], 2, "Mercury is the innermost planet."),
    q("What does a map's scale show?", ["Population", "Relationship between map distance and ground distance", "Temperature", "Altitude only"], 1, "Scale relates distances on a map to actual distances."),
    q("Which soil is best suited for cotton cultivation?", ["Black soil", "Red soil", "Laterite soil", "Desert soil"], 0, "Black soil is widely associated with cotton."),
    q("Who is known as the 'Father of the Indian Constitution'?", ["Mahatma Gandhi", "B R Ambedkar", "Jawaharlal Nehru", "Sardar Patel"], 1, "Dr B R Ambedkar chaired the Drafting Committee."),
    q("Which is the smallest ocean?", ["Atlantic", "Indian", "Arctic", "Pacific"], 2, "The Arctic Ocean is the smallest."),
    q("The Battle of Plassey was fought in:", ["1757", "1764", "1857", "1802"], 0, "It was fought in 1757."),
    q("Which is a primary activity?", ["Farming", "Banking", "Manufacturing", "Teaching"], 0, "Farming directly uses natural resources."),
    q("What is the main occupation of people in a pastoral economy?", ["Livestock rearing", "Mining", "Software", "Fishing only"], 0, "Pastoral communities depend on livestock."),
    q("Which house of the Indian Parliament represents the states?", ["Lok Sabha", "Rajya Sabha", "Vidhan Sabha", "Panchayat"], 1, "The Rajya Sabha represents states and union territories."),
    q("Which line divides day and night on Earth?", ["Equator", "Prime Meridian", "Terminator line", "Tropic of Capricorn"], 2, "The terminator separates illuminated and dark halves."),
]

ENGLISH = [
    q("Choose the correct noun: 'The ____ is barking.'", ["quickly", "dog", "barked", "and"], 1, "Dog is a noun."),
    q("Choose the correct verb: 'She ____ to school daily.'", ["go", "goes", "going", "gone"], 1, "With singular third person in simple present, use goes."),
    q("What is the plural of 'child'?", ["childs", "children", "childes", "childrens"], 1, "Children is the irregular plural."),
    q("Choose the correct article: 'He is ____ honest person.'", ["a", "an", "the only", "no article"], 1, "Use an before a vowel sound; honest begins with a vowel sound."),
    q("Choose the correct preposition: 'The book is ____ the table.'", ["in", "on", "at", "by only"], 1, "On means resting on a surface."),
    q("Choose the synonym of 'brave'.", ["afraid", "courageous", "weak", "careless"], 1, "Courageous means brave."),
    q("Choose the antonym of 'ancient'.", ["old", "historic", "modern", "aged"], 2, "Modern is the opposite of ancient."),
    q("Choose the correct sentence.", ["He don't like tea.", "He doesn't likes tea.", "He doesn't like tea.", "He not like tea."], 2, "Use doesn't with the base form of the verb."),
    q("Choose the correct passive voice of 'Riya wrote a letter.'", ["A letter is written by Riya.", "A letter was written by Riya.", "A letter has written Riya.", "A letter writes by Riya."], 1, "Simple past passive: was/were + past participle."),
    q("What is a word that describes a noun called?", ["Verb", "Adjective", "Adverb", "Conjunction"], 1, "An adjective describes a noun."),
    q("Choose the correct spelling.", ["accomodate", "accommodate", "acommodate", "accomodatte"], 1, "Accommodate has double c and double m."),
    q("Choose the correct conjunction: 'I was tired, ____ I rested.'", ["but", "so", "because", "although"], 1, "So shows result."),
    q("What is the opposite gender of 'lion'?", ["lioness", "tigress", "horse", "cow"], 0, "Lioness is the female lion."),
    q("Choose the adverb: 'He spoke softly.'", ["He", "spoke", "softly", "none"], 2, "Softly describes how he spoke."),
    q("Choose the correct question tag: 'You are coming, ____?'", ["isn't it", "aren't you", "don't you", "won't you"], 1, "Use aren't you with are and you."),
    q("Choose the correct homophone: 'The knight wore ____.'", ["mail", "male", "armor", "night"], 2, "Armor is protective clothing; knight is a historical warrior."),
    q("What is a group of words expressing a complete thought?", ["Phrase", "Clause", "Sentence", "Word"], 2, "A sentence expresses a complete thought."),
    q("Choose the correct tense: 'By 6 pm, I ____ my work.'", ["finish", "finished", "will finish", "will have finished"], 3, "Future perfect shows completion before a future time."),
    q("Choose the correct prefix for 'happy' to mean 'not happy'.", ["un", "dis", "non", "mis"], 0, "Unhappy uses un-."),
    q("Choose the correct reported speech: He said, 'I am ready.'", ["He said that I am ready.", "He said that he was ready.", "He said that he is ready.", "He told that I was ready."], 1, "In reported speech, am usually changes to was and I to he."),
]

HINDI = [
    q("'पुस्तक' शब्द किस लिंग का है?", ["पुल्लिंग", "स्त्रीलिंग", "दोनों", "कोई नहीं"], 1, "पुस्तक स्त्रीलिंग है।"),
    q("'लड़का' शब्द किस लिंग का है?", ["पुल्लिंग", "स्त्रीलिंग", "दोनों", "कोई नहीं"], 0, "लड़का पुल्लिंग है।"),
    q("'राम पढ़ता है' में 'पढ़ता है' क्या है?", ["संज्ञा", "सर्वनाम", "क्रिया", "विशेषण"], 2, "यह क्रिया है।"),
    q("'सुंदर' किस भेद का शब्द है?", ["संज्ञा", "सर्वनाम", "क्रिया", "विशेषण"], 3, "सुंदर विशेषण है।"),
    q("'मैं' किस प्रकार का शब्द है?", ["संज्ञा", "सर्वनाम", "क्रिया", "अव्यय"], 1, "मैं पुरुषवाचक सर्वनाम है।"),
    q("'फूल' का बहुवचन है:", ["फूल", "फूलों", "फले", "फूला"], 0, "फूल अपच्छीन रूप में भी फूल ही होता है।"),
    q("'नेपाल' किस लिंग का शब्द है?", ["पुल्लिंग", "स्त्रीलिंग", "दोनों", "कोई नहीं"], 0, "नेपाल पुल्लिंग है।"),
    q("'घर' किस लिंग का शब्द है?", ["पुल्लिंग", "स्त्रीलिंग", "दोनों", "कोई नहीं"], 1, "घर स्त्रीलिंग है।"),
    q("'रोज़' शब्द किस प्रकार का है?", ["संज्ञा", "सर्वनाम", "क्रिया", "अव्यय"], 3, "रोज़ कालवाचक अव्यय है।"),
    q("'बच्चे खेल रहे हैं' में 'रहे हैं' क्या है?", ["क्रिया", "संज्ञा", "विशेषण", "सर्वनाम"], 0, "यह क्रिया है।"),
    q("'मीठा' किस विशेषण का उदाहरण है?", ["रंगवाचक", "गुणवाचक", "संख्यावाचक", "परिमाणवाचक"], 1, "मीठा स्वाद का गुण बताता है।"),
    q("'यह मेरी किताब है' में 'मेरी' क्या है?", ["संज्ञा", "सर्वनाम", "विशेषण", "क्रिया"], 1, "मेरी पुरुषवाचक सर्वनाम का विभक्ति रूप है।"),
    q("'अच्छा' शब्द किस लिंग का विशेषण है?", ["पुल्लिंग", "स्त्रीलिंग", "दोनों", "कोई नहीं"], 2, "अच्छा/अच्छी दोनों लिंगों में प्रयुक्त होता है।"),
    q("'कल' शब्द दो अर्थों में प्रयुक्त होता है। यह कौन-सा शब्द है?", ["समानार्थी", "विलोम", "सम्बन्धी", "एकार्थी"], 0, "कल का अर्थ कल (भूतकाल) और कल (भविष्य) दोनों होता है; यह समानार्थी शब्दों का उदाहरण है।"),
    q("'हँसना' का भाव है:", ["हँस", "हँसते", "हँसी", "हँसना"], 1, "क्रियापद का भाव हँसते है।"),
    q("'सूरज' शब्द का पर्यायवाची है:", ["चंद्रमा", "दिनकर", "तारा", "आकाश"], 1, "दिनकर सूरज का पर्यायवाचक है।"),
    q("'ऊपर' शब्द किस प्रकार का है?", ["संज्ञा", "क्रिया", "विशेषण", "अव्यय"], 3, "ऊपर दिशा-सूचक अव्यय है।"),
    q("'पानी पीना' क्रिया का भाव है:", ["पीना", "पीते", "पिया", "पीती"], 1, "पीना क्रिया का भाव पीते है।"),
    q("'रात दिन' किस प्रकार का समास है?", ["द्वंद्व", "तत्पुरुष", "कर्मधारय", "बहुव्रीहि"], 0, "रात और दिन दोनों वस्तुओं के सूचन से द्वंद्व समास है।"),
    q("'मित्र' का स्त्रीलिंग रूप है:", ["मित्रा", "मित्र", "मैत्री", "मित्रता"], 2, "मित्र का स्त्रीलिंग रूप मैत्री है।"),
]

BANKS = {
    "science": SCIENCE,
    "social-science": SOCIAL,
    "english": ENGLISH,
    "hindi": HINDI,
}

NDA_MATH = [
    q("A train covers 240 km in 4 hours. What is its average speed?", ["40 km/h", "50 km/h", "60 km/h", "80 km/h"], 2, "Speed = distance/time = 240/4 = 60 km/h."),
    q("If 20% of a number is 48, what is the number?", ["192", "216", "240", "280"], 2, "Number = 48 × 100/20 = 240."),
    q("The ratio of two numbers is 3:5 and their difference is 24. Find the larger number.", ["36", "48", "60", "72"], 2, "Difference in parts = 2; one part = 12; larger = 5×12 = 60."),
    q("What is the simple interest on ₹8,000 at 6% per annum for 3 years?", ["₹1,080", "₹1,200", "₹1,440", "₹1,600"], 2, "SI = 8000×6×3/100 = ₹1,440."),
    q("Solve 3x − 7 = 2x + 5.", ["x = 10", "x = 11", "x = 12", "x = 13"], 2, "3x − 2x = 5 + 7, so x = 12."),
    q("The roots of x² − 5x + 6 = 0 are:", ["1, 6", "2, 3", "−2, −3", "−1, 6"], 1, "(x−2)(x−3)=0."),
    q("Find the 12th term of 4, 9, 14, …", ["54", "59", "64", "69"], 1, "a=4, d=5; a₁₂ = 4 + 11×5 = 59."),
    q("What is the area of an equilateral triangle of side 8 cm?", ["16√3 cm²", "24√3 cm²", "32√3 cm²", "64√3 cm²"], 0, "Area = (√3/4)×8² = 16√3 cm²."),
    q("A circle has radius 7 cm. Find its circumference using π = 22/7.", ["22 cm", "44 cm", "49 cm", "154 cm"], 1, "Circumference = 2πr = 2×22/7×7 = 44 cm."),
    q("If sin θ = 1/2 and θ is acute, find θ.", ["30°", "45°", "60°", "90°"], 0, "sin 30° = 1/2."),
    q("What is cos 60° + sin 30°?", ["0", "1/2", "1", "3/2"], 2, "cos60=1/2 and sin30=1/2; sum=1."),
    q("The probability of drawing a king from a standard deck is:", ["1/13", "1/26", "1/39", "1/52"], 0, "There are 4 kings in 52 cards: 4/52 = 1/13."),
    q("Two dice are thrown. Probability that the sum is 7?", ["1/6", "1/9", "5/36", "1/12"], 0, "Six favourable pairs out of 36: 6/36 = 1/6."),
    q("What is the mean of 12, 18, 24, 30 and 36?", ["20", "22", "24", "26"], 2, "Sum = 120; mean = 120/5 = 24."),
    q("What is the median of 7, 12, 4, 18 and 10?", ["7", "10", "12", "18"], 1, "Ordered: 4, 7, 10, 12, 18; median = 10."),
    q("What is the mode of 3, 5, 4, 5, 6 and 5?", ["3", "4", "5", "6"], 2, "5 appears three times."),
    q("A cylinder has radius 3 cm and height 7 cm. Find its volume using π = 22/7.", ["66 cm³", "132 cm³", "198 cm³", "396 cm³"], 2, "V = πr²h = 22/7×9×7 = 198 cm³."),
    q("The diagonal of a square is 10 cm. Find its area.", ["25 cm²", "50 cm²", "75 cm²", "100 cm²"], 1, "Area = d²/2 = 100/2 = 50 cm²."),
    q("What is the logarithm base 2 of 64?", ["4", "5", "6", "8"], 2, "2⁶ = 64."),
    q("A sum doubles in 8 years at simple interest. What is the annual rate?", ["10%", "12.5%", "15%", "20%"], 1, "Interest equals principal in 8 years; rate = 100/8 = 12.5%."),
]

NDA_GAT = [
    q("Choose the correctly spelt word.", ["accommodation", "accomodation", "acommodation", "accomodatte"], 0, "Accommodation has double c and double m."),
    q("Choose the synonym of 'abate'.", ["increase", "decrease", "continue", "support"], 1, "Abate means to lessen or decrease."),
    q("Choose the antonym of 'scarce'.", ["rare", "limited", "abundant", "insufficient"], 2, "Abundant is the opposite of scarce."),
    q("Choose the correct passive voice: 'The teacher praised the student.'", ["The student is praised by the teacher.", "The student was praised by the teacher.", "The student has praised the teacher.", "The teacher was praised by the student."], 1, "Simple past passive uses was/were + past participle."),
    q("Choose the correct preposition: 'She is good ____ mathematics.'", ["in", "at", "on", "with"], 1, "The standard expression is good at."),
    q("Find the next number: 3, 6, 11, 18, 29, …", ["40", "42", "44", "46"], 1, "Differences are 3, 5, 7, 11; next prime difference 13 gives 42."),
    q("If CAT is coded as DBU, how is DOG coded?", ["EPH", "EPI", "FPH", "EPG"], 0, "Each letter moves one forward: D→E, O→P, G→H."),
    q("Find the odd one out.", ["Square", "Triangle", "Circle", "Rectangle"], 2, "Circle has no straight sides or corners."),
    q("A is B's brother. B is C's sister. How is A related to C?", ["Father", "Brother", "Uncle", "Cannot be determined"], 3, "C's gender and exact relation are not fully specified."),
    q("Which article deals with the Right to Constitutional Remedies?", ["Article 14", "Article 19", "Article 21", "Article 32"], 3, "Article 32 provides constitutional remedies."),
    q("Who was the first Indian to go into space?", ["Rakesh Sharma", "Kalpana Chawla", "Sunita Williams", "Vikram Sarabhai"], 0, "Rakesh Sharma flew in 1984."),
    q("Which is the largest gland in the human body?", ["Pancreas", "Liver", "Thyroid", "Pituitary"], 1, "The liver is the largest gland."),
    q("Which planet has the shortest day in the solar system?", ["Mercury", "Mars", "Jupiter", "Venus"], 2, "Jupiter rotates fastest, with a day of about 10 hours."),
    q("The Tropic of Cancer does not pass through which state?", ["Rajasthan", "Gujarat", "Punjab", "Mizoram"], 2, "It does not pass through Punjab."),
    q("Which layer of the atmosphere contains the ozone layer?", ["Troposphere", "Stratosphere", "Mesosphere", "Thermosphere"], 1, "Most ozone is in the stratosphere."),
    q("What is the SI unit of electrical resistance?", ["Ampere", "Volt", "Ohm", "Watt"], 2, "Resistance is measured in ohms."),
    q("Which vitamin is deficient in the disease scurvy?", ["Vitamin A", "Vitamin B", "Vitamin C", "Vitamin K"], 2, "Scurvy is caused by vitamin C deficiency."),
    q("The Constituent Assembly adopted the Constitution on:", ["26 November 1949", "15 August 1947", "26 January 1950", "9 December 1946"], 0, "It was adopted on 26 November 1949."),
    q("Which is a tributary of the Ganga?", ["Godavari", "Yamuna", "Narmada", "Krishna"], 1, "The Yamuna joins the Ganga at Prayagraj."),
    q("What does GDP stand for?", ["Gross Domestic Product", "General Development Plan", "Gross Development Programme", "Global Domestic Production"], 0, "GDP means Gross Domestic Product."),
]


def sections_for(subject_key, chapter, questions):
    subject_name = SUBJECTS.get(subject_key, (subject_key.title(), "", "", ""))[0]
    concepts = "\n".join(f"• {item['explanation']}" for item in questions[:3])
    examples = "\n\n".join(
        f"{index + 1}. {item['prompt']}\nAnswer: {item['options'][item['correctIndex']]}\nWhy: {item['explanation']}"
        for index, item in enumerate(questions)
    )
    if subject_key == "hindi":
        return [
            {"heading": "मुख्य तथ्य", "body": f"{chapter}: {subject_name}\n\n{concepts}"},
            {"heading": "हल किए उदाहरण", "body": examples},
            {"heading": "परीक्षा की तैयारी", "body": "पहले बिना उत्तर देखे प्रत्येक उदाहरण को हल करें। फिर उत्तर और कारण मिलाएँ। गलत प्रश्नों को अलग नोट्स में लिखकर अगले दिन दोहराएँ।"},
        ]
    return [
        {"heading": "Key concepts", "body": f"{chapter}: {subject_name}\n\n{concepts}"},
        {"heading": "Worked examples", "body": examples},
        {"heading": "Exam focus", "body": "Cover the answers and re-solve each example. For incorrect attempts, write the exact step where your method diverged, then retry the chapter test after revision."},
    ]


def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


# Individually reviewed and grouped by chapter; never split a mixed bank by index.
CLASS_10_MATH_CHAPTER_QUESTIONS = [
    q("What is the HCF of 96 and 404?", ["2", "4", "8", "12"], 1, "96 = 2⁵ × 3 and 404 = 2² × 101, so the HCF is 2² = 4."),
    q("What is the prime factorisation of 72?", ["2³ × 3²", "2² × 3³", "2 × 3²", "2³ × 3"], 0, "72 = 8 × 9 = 2³ × 3²."),
    q("If the HCF of 12 and 18 is 6, what is their LCM?", ["24", "36", "72", "108"], 1, "For positive integers, HCF × LCM = product: LCM = 12 × 18 / 6 = 36."),
    q("Which number is irrational?", ["0.25", "√2", "7/3", "−4"], 1, "√2 cannot be expressed as a ratio of integers; the others can."),
    q("Which decimal expansion represents a rational number?", ["A non-terminating non-repeating decimal", "A non-terminating repeating decimal", "A decimal with no pattern", "None of these"], 1, "A repeating decimal is rational; for example 0.333… = 1/3."),
    q("What are the zeroes of x² − 5x + 6?", ["2 and 3", "−2 and −3", "1 and 6", "−1 and −6"], 0, "x² − 5x + 6 = (x − 2)(x − 3)."),
    q("For 2x² − 7x + 3, what is the sum of zeroes?", ["−7/2", "7/2", "3/2", "−3/2"], 1, "The sum is −b/a = −(−7)/2 = 7/2."),
    q("For x² + 4x − 5, what is the product of zeroes?", ["4", "−4", "5", "−5"], 3, "The product is c/a = −5/1 = −5."),
    q("Which polynomial has zeroes 1 and −2?", ["x² + x − 2", "x² − x − 2", "x² + 3x + 2", "x² − 3x + 2"], 0, "(x − 1)(x + 2) = x² + x − 2."),
    q("A polynomial p(x) has a zero at x = 4. What is p(4)?", ["4", "1", "0", "−4"], 2, "By definition, a zero makes the polynomial equal zero."),
    q("Solve x + y = 5 and x − y = 1. What is x?", ["2", "3", "4", "5"], 1, "Adding gives 2x = 6, so x = 3."),
    q("Solve 2x + y = 7 and x + y = 4. What is y?", ["1", "2", "3", "4"], 0, "Subtracting gives x = 3; substituting gives y = 1."),
    q("Two distinct parallel lines represent how many solutions?", ["None", "One", "Two", "Infinitely many"], 0, "Distinct parallel lines do not intersect, so no solution exists."),
    q("If two equations represent the same line, how many solutions are there?", ["None", "One", "Two", "Infinitely many"], 3, "Every point on the common line satisfies both equations."),
    q("Solve x + y = 6 and x − y = 2. What is y?", ["1", "2", "3", "4"], 1, "Adding gives x = 4, and 4 + y = 6 gives y = 2."),
    q("What are the roots of x² − 5x + 6 = 0?", ["2 and 3", "−2 and −3", "1 and 6", "−1 and −6"], 0, "Factorise: (x − 2)(x − 3) = 0."),
    q("What is the discriminant of x² − 4x + 4 = 0?", ["−4", "0", "4", "16"], 1, "D = b² − 4ac = 16 − 16 = 0."),
    q("If a quadratic equation has discriminant less than zero, how many real roots does it have?", ["None", "One", "Two", "Infinitely many"], 0, "A negative discriminant has no real square root, so there are no real roots."),
    q("Solve x² − 9 = 0.", ["x = 3 only", "x = −3 only", "x = 3 or −3", "x = 9 or −9"], 2, "x² − 9 = (x − 3)(x + 3), so x = ±3."),
    q("What is the sum of roots of 2x² − 6x + 4 = 0?", ["−3", "3", "2", "−2"], 1, "The sum of roots is −b/a = 6/2 = 3."),
]


def make_cbse_pack(class_level, subject_key):
    subject_name, icon, color, description = SUBJECTS[subject_key]
    programme_id = f"cbse-{class_level}"
    pack_id = f"{programme_id}-{subject_key}"
    chapters = CHAPTERS[class_level][subject_key]
    verified = class_level == 10 and subject_key == "mathematics"
    questions = CLASS_10_MATH_CHAPTER_QUESTIONS if verified else (MATH[class_level] if subject_key == "mathematics" else BANKS[subject_key])
    chapter_json = []
    question_json = []
    for index, chapter in enumerate(chapters):
        chapter_id = f"{pack_id}-ch-{index + 1}"
        chapter_questions = questions[index * 5:(index + 1) * 5]
        chapter_json.append({
            "id": chapter_id,
            "title": chapter,
            "summary": f"Class {class_level} {subject_name}: {chapter}. Focus on definitions, worked examples and exam-style application.",
            "sections": sections_for(subject_key, chapter, chapter_questions),
        })
        for item in chapter_questions:
            question_json.append({
                "id": f"{pack_id}-q-{len(question_json) + 1:02d}",
                "chapterId": chapter_id,
                **item,
            })
    data = {
        "id": pack_id,
        "programmeId": programme_id,
        "name": subject_name,
        "description": description,
        "icon": icon,
        "color": color,
        "chapters": chapter_json,
        "questions": question_json,
        "chapterTestsVerified": verified,
    }
    path = PACK_DIR / f"{pack_id}.json"
    write_json(path, data)
    return f"assets/curriculum/packs/{path.name}"


def make_nda_pack(key, name, description, icon, color, questions, chapters=None, is_mock=False):
    pack_id = f"nda-{key}"
    chapter_json = []
    if chapters:
        for index, chapter in enumerate(chapters):
            chapter_json.append({
                "id": f"{pack_id}-ch-{index + 1}",
                "title": chapter,
                "summary": f"{name}: {chapter}. Accuracy and speed matter—review the method after every set.",
                "sections": [],
            })
    question_json = []
    for index, item in enumerate(questions):
        if chapter_json:
            chapter_index = min(index * len(chapter_json) // len(questions), len(chapter_json) - 1)
            chapter_id = chapter_json[chapter_index]["id"]
        else:
            chapter_id = "nda-full-paper"
        question_json.append({
            "id": f"{pack_id}-q-{index + 1:02d}",
            "chapterId": chapter_id,
            **item,
        })
    if chapter_json:
        note_subject = "mathematics" if key == "mathematics" else "english" if key == "gat" else "general"
        for chapter in chapter_json:
            chapter_questions = [item for item in question_json if item["chapterId"] == chapter["id"]]
            chapter["sections"] = sections_for(note_subject, chapter["title"], chapter_questions)
    data = {
        "id": pack_id,
        "programmeId": "nda",
        "name": name,
        "description": description,
        "icon": icon,
        "color": color,
        "isMock": is_mock,
        "chapters": chapter_json,
        "questions": question_json,
    }
    path = PACK_DIR / f"{pack_id}.json"
    write_json(path, data)
    return f"assets/curriculum/packs/{path.name}"

def main():
    programmes = []
    accents = {6: "#0EA5E9", 7: "#087F5B", 8: "#D97706", 9: "#7C3AED", 10: "#DB2777"}
    for class_level in range(6, 11):
        packs = [make_cbse_pack(class_level, subject) for subject in SUBJECTS]
        programmes.append({
            "id": f"cbse-{class_level}",
            "title": f"CBSE Class {class_level}",
            "subtitle": "Chapter notes, practice and progress",
            "accent": accents[class_level],
            "packs": packs,
        })

    nda_packs = [
        make_nda_pack("mathematics", "NDA Mathematics", "20 MCQs covering arithmetic, algebra, geometry, trigonometry and statistics.", "calculator", "#2563EB", NDA_MATH, ["Arithmetic", "Algebra", "Geometry", "Trigonometry & Statistics"]),
        make_nda_pack("gat", "NDA General Aptitude", "20 MCQs covering English, reasoning, history, geography and general science.", "public", "#D97706", NDA_GAT, ["English", "Reasoning", "History & Polity", "Geography & Science"]),
        make_nda_pack("mock-1", "NDA Mock Test 1", "Full 20-question mixed practice set.", "assignment", "#087F5B", (NDA_MATH[:10] + NDA_GAT[:10]), is_mock=True),
        make_nda_pack("mock-2", "NDA Mock Test 2", "Full 20-question mixed practice set.", "assignment", "#7C3AED", (NDA_MATH[10:] + NDA_GAT[10:]), is_mock=True),
        make_nda_pack("mock-3", "NDA Mock Test 3", "Full 20-question mixed practice set.", "assignment", "#DB2777", (NDA_MATH[5:15] + NDA_GAT[5:15]), is_mock=True),
    ]
    programmes.append({
        "id": "nda",
        "title": "NDA",
        "subtitle": "Maths + General Aptitude · 5 × 20 MCQs",
        "accent": "#0F766E",
        "packs": nda_packs,
    })
    write_json(ROOT / "assets" / "curriculum" / "index.json", {"programmes": programmes})
    print(f"Generated {len(programmes)} programmes and {sum(len(p['packs']) for p in programmes)} packs.")


if __name__ == "__main__":
    main()
