// The two screens of the made-up recording in sample-recording.mjs: a shop and its checkout.

export const WIDTH = 411;
export const HEIGHT = 891;

const purple = "#6750a4";
export const text = (
  id,
  x,
  y,
  width,
  height,
  value,
  style = {},
  more = {},
) => ({
  id,
  type: "text",
  x,
  y,
  width,
  height,
  text: value,
  style,
  ...more,
});

const product = (id, y, name, price, color) => ({
  id,
  type: "view",
  x: 16,
  y,
  width: 379,
  height: 96,
  style: { backgroundColor: "#ffffff", borderRadius: 16, elevation: 2 },
  children: [
    {
      id: id + 1,
      type: "image",
      x: 12,
      y: 12,
      width: 72,
      height: 72,
      style: { borderRadius: 12, backgroundColor: color },
    },
    text(id + 2, 100, 16, 200, 22, name, {
      fontSize: 16,
      fontWeight: 600,
      color: "#1d1b20",
    }),
    text(id + 3, 100, 42, 200, 20, price, { fontSize: 14, color: "#49454f" }),
    {
      id: id + 4,
      type: "view",
      x: 291,
      y: 30,
      width: 76,
      height: 36,
      identifier: `add_${id}`,
      style: { backgroundColor: purple, borderRadius: 18 },
      children: [
        text(id + 5, 0, 9, 76, 18, "Add", {
          fontSize: 13,
          fontWeight: 600,
          color: "#ffffff",
          textAlign: "center",
        }),
      ],
    },
  ],
});

export const shopScreen = {
  id: 1,
  type: "root",
  width: WIDTH,
  height: HEIGHT,
  children: [
    {
      id: 2,
      type: "view",
      x: 0,
      y: 0,
      width: WIDTH,
      height: HEIGHT,
      style: { backgroundColor: "#f7f2fa" },
      children: [
        {
          id: 3,
          type: "view",
          x: 0,
          y: 0,
          width: WIDTH,
          height: 104,
          style: {
            backgroundGradient: {
              type: "linear",
              from: [0, 0],
              to: [1, 1],
              stops: [
                { offset: 0, color: "#6750a4" },
                { offset: 1, color: "#b69df8" },
              ],
            },
          },
          children: [
            text(4, 16, 48, 220, 34, "Corner Shop", {
              fontSize: 26,
              fontWeight: 700,
              color: "#ffffff",
            }),
            {
              id: 5,
              type: "view",
              x: 331,
              y: 46,
              width: 64,
              height: 36,
              identifier: "cart_button",
              style: {
                backgroundColor: "#ffffff33",
                borderRadius: 18,
                borderWidth: 1,
                borderColor: "#ffffff",
              },
              children: [
                text(6, 0, 8, 62, 18, "Cart 0", {
                  fontSize: 13,
                  fontWeight: 600,
                  color: "#ffffff",
                  textAlign: "center",
                }),
              ],
            },
          ],
        },
        {
          id: 10,
          type: "view",
          x: 0,
          y: 104,
          width: WIDTH,
          height: 787,
          scrollY: 0,
          children: [
            text(
              11,
              16,
              16,
              379,
              44,
              "Fresh today. Free delivery on orders over 20.00",
              { fontSize: 15, color: "#49454f", lineHeight: 22 },
              {
                lineBreaks: [13],
                spans: [
                  {
                    start: 13,
                    end: 26,
                    style: { fontWeight: 700, color: purple },
                  },
                ],
              },
            ),
            product(20, 76, "Sourdough loaf", "4.50", "#ffd8a8"),
            product(30, 188, "Oat milk, 1 l", "2.20", "#d0ebff"),
            product(40, 300, "Free-range eggs", "3.80", "#fff3bf"),
            product(50, 412, "Olive oil, 500 ml", "8.90", "#d8f5a2"),
            product(60, 524, "Dark chocolate", "2.95", "#e5dbff"),
            {
              id: 70,
              type: "placeholder",
              x: 16,
              y: 636,
              width: 379,
              height: 160,
              label: "map",
              style: { borderRadius: 16 },
            },
            product(80, 812, "Coffee beans", "11.00", "#ffc9c9"),
            product(90, 924, "Sea salt", "1.60", "#c5f6fa"),
            text(99, 16, 1040, 379, 20, "That is everything for today.", {
              fontSize: 13,
              color: "#79747e",
              textAlign: "center",
            }),
          ],
        },
      ],
    },
  ],
};

const field = (id, y, label, inputType, value, masked) => ({
  id,
  type: "input",
  x: 16,
  y,
  width: 379,
  height: 56,
  inputType,
  value,
  ...(masked ? { masked: true } : {}),
  style: {
    borderRadius: 8,
    borderWidth: 1,
    borderColor: "#79747e",
    fontSize: 16,
    color: "#1d1b20",
    backgroundColor: "#ffffff",
  },
  children: [
    text(id + 1, 12, -9, label.length * 7 + 10, 16, label, {
      fontSize: 12,
      color: purple,
      backgroundColor: "#f7f2fa",
    }),
  ],
});

export const checkoutScreen = {
  id: 1,
  type: "root",
  width: WIDTH,
  height: HEIGHT,
  children: [
    {
      id: 100,
      type: "view",
      x: 0,
      y: 0,
      width: WIDTH,
      height: HEIGHT,
      style: { backgroundColor: "#f7f2fa" },
      children: [
        text(101, 16, 56, 300, 34, "Checkout", {
          fontSize: 26,
          fontWeight: 700,
          color: "#1d1b20",
        }),
        text(102, 16, 100, 379, 20, "Total: 6.70", {
          fontSize: 15,
          color: "#49454f",
        }),
        field(110, 148, "Email", "email", "", true),
        field(120, 228, "Card number", "number", "", true),
        {
          id: 130,
          type: "checkbox",
          x: 16,
          y: 310,
          width: 24,
          height: 24,
          checked: false,
        },
        text(131, 52, 312, 300, 20, "Save this card", {
          fontSize: 15,
          color: "#1d1b20",
        }),
        {
          id: 132,
          type: "switch",
          x: 16,
          y: 354,
          width: 52,
          height: 32,
          checked: true,
        },
        text(133, 80, 360, 300, 20, "Send me the receipt", {
          fontSize: 15,
          color: "#1d1b20",
        }),
        text(134, 16, 410, 300, 20, "Tip", { fontSize: 15, color: "#1d1b20" }),
        {
          id: 135,
          type: "slider",
          x: 16,
          y: 436,
          width: 379,
          height: 32,
          value: 0,
          min: 0,
          max: 20,
        },
        {
          id: 136,
          type: "progress",
          x: 16,
          y: 492,
          width: 379,
          height: 4,
          value: 0.5,
          shape: "linear",
        },
        {
          id: 140,
          type: "view",
          x: 16,
          y: 780,
          width: 379,
          height: 56,
          identifier: "pay_button",
          style: {
            backgroundColor: purple,
            borderRadius: 28,
            shadow: { color: "#00000040", offsetY: 2, blur: 6 },
          },
          children: [
            text(141, 0, 18, 379, 20, "Pay now", {
              fontSize: 14,
              fontWeight: 500,
              color: "#ffffff",
              textAlign: "center",
            }),
          ],
        },
      ],
    },
  ],
};
