using UnityEngine;
#if ENABLE_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif

namespace CommonDream.Unity
{
    /// <summary>
    /// Keyboard + gamepad reads for menus and walking, matching the Godot build's controls:
    /// arrows / Tab / D-pad move between buttons, Enter / Space / gamepad South press, 1-9 press the
    /// nth button, E (or gamepad South when close) talks, WASD / arrows / left stick walk.
    /// </summary>
    public static class PlayInput
    {
        public static bool MenuUp()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            var gp = Gamepad.current;
            return (kb != null && (kb.upArrowKey.wasPressedThisFrame || (kb.tabKey.wasPressedThisFrame && kb.shiftKey.isPressed))) ||
                   (gp != null && gp.dpad.up.wasPressedThisFrame);
#else
            return Input.GetKeyDown(KeyCode.UpArrow) ||
                   (Input.GetKeyDown(KeyCode.Tab) && (Input.GetKey(KeyCode.LeftShift) || Input.GetKey(KeyCode.RightShift)));
#endif
        }

        public static bool MenuDown()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            var gp = Gamepad.current;
            return (kb != null && (kb.downArrowKey.wasPressedThisFrame || (kb.tabKey.wasPressedThisFrame && !kb.shiftKey.isPressed))) ||
                   (gp != null && gp.dpad.down.wasPressedThisFrame);
#else
            return Input.GetKeyDown(KeyCode.DownArrow) ||
                   (Input.GetKeyDown(KeyCode.Tab) && !(Input.GetKey(KeyCode.LeftShift) || Input.GetKey(KeyCode.RightShift)));
#endif
        }

        /// <summary>-1 for left, +1 for right, 0 for neither (cycles a focused rule toggle).</summary>
        public static int MenuSideways()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            var gp = Gamepad.current;
            if ((kb != null && kb.leftArrowKey.wasPressedThisFrame) || (gp != null && gp.dpad.left.wasPressedThisFrame)) return -1;
            if ((kb != null && kb.rightArrowKey.wasPressedThisFrame) || (gp != null && gp.dpad.right.wasPressedThisFrame)) return 1;
            return 0;
#else
            if (Input.GetKeyDown(KeyCode.LeftArrow)) return -1;
            if (Input.GetKeyDown(KeyCode.RightArrow)) return 1;
            return 0;
#endif
        }

        public static bool MenuPress()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            var gp = Gamepad.current;
            return (kb != null && (kb.enterKey.wasPressedThisFrame || kb.numpadEnterKey.wasPressedThisFrame || kb.spaceKey.wasPressedThisFrame)) ||
                   (gp != null && gp.buttonSouth.wasPressedThisFrame);
#else
            return Input.GetKeyDown(KeyCode.Return) || Input.GetKeyDown(KeyCode.KeypadEnter) ||
                   Input.GetKeyDown(KeyCode.Space) || Input.GetKeyDown(KeyCode.JoystickButton0);
#endif
        }

        public static bool Talk()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            return kb != null && kb.eKey.wasPressedThisFrame;
#else
            return Input.GetKeyDown(KeyCode.E);
#endif
        }

        /// <summary>The digit 1-9 pressed this frame, or 0.</summary>
        public static int DigitPressed()
        {
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            if (kb == null) return 0;
            if (kb.digit1Key.wasPressedThisFrame || kb.numpad1Key.wasPressedThisFrame) return 1;
            if (kb.digit2Key.wasPressedThisFrame || kb.numpad2Key.wasPressedThisFrame) return 2;
            if (kb.digit3Key.wasPressedThisFrame || kb.numpad3Key.wasPressedThisFrame) return 3;
            if (kb.digit4Key.wasPressedThisFrame || kb.numpad4Key.wasPressedThisFrame) return 4;
            if (kb.digit5Key.wasPressedThisFrame || kb.numpad5Key.wasPressedThisFrame) return 5;
            if (kb.digit6Key.wasPressedThisFrame || kb.numpad6Key.wasPressedThisFrame) return 6;
            if (kb.digit7Key.wasPressedThisFrame || kb.numpad7Key.wasPressedThisFrame) return 7;
            if (kb.digit8Key.wasPressedThisFrame || kb.numpad8Key.wasPressedThisFrame) return 8;
            if (kb.digit9Key.wasPressedThisFrame || kb.numpad9Key.wasPressedThisFrame) return 9;
            return 0;
#else
            for (int n = 1; n <= 9; n++)
                if (Input.GetKeyDown((KeyCode)((int)KeyCode.Alpha1 + (n - 1)))) return n;
            return 0;
#endif
        }

        /// <summary>Walk input. Arrow keys walk only when no menu is using them.</summary>
        public static Vector2 Move(bool arrowsWalk)
        {
            float x = 0f;
            float y = 0f;
#if ENABLE_INPUT_SYSTEM
            var kb = Keyboard.current;
            if (kb != null)
            {
                if (kb.aKey.isPressed || (arrowsWalk && kb.leftArrowKey.isPressed)) x -= 1f;
                if (kb.dKey.isPressed || (arrowsWalk && kb.rightArrowKey.isPressed)) x += 1f;
                if (kb.sKey.isPressed || (arrowsWalk && kb.downArrowKey.isPressed)) y -= 1f;
                if (kb.wKey.isPressed || (arrowsWalk && kb.upArrowKey.isPressed)) y += 1f;
            }
            var gp = Gamepad.current;
            if (gp != null)
            {
                Vector2 stick = gp.leftStick.ReadValue();
                if (stick.sqrMagnitude > 0.09f)
                {
                    x += stick.x;
                    y += stick.y;
                }
            }
#else
            if (Input.GetKey(KeyCode.A) || (arrowsWalk && Input.GetKey(KeyCode.LeftArrow))) x -= 1f;
            if (Input.GetKey(KeyCode.D) || (arrowsWalk && Input.GetKey(KeyCode.RightArrow))) x += 1f;
            if (Input.GetKey(KeyCode.S) || (arrowsWalk && Input.GetKey(KeyCode.DownArrow))) y -= 1f;
            if (Input.GetKey(KeyCode.W) || (arrowsWalk && Input.GetKey(KeyCode.UpArrow))) y += 1f;
#endif
            return Vector2.ClampMagnitude(new Vector2(x, y), 1f);
        }

        public static bool PrimaryClick()
        {
#if ENABLE_INPUT_SYSTEM
            return Mouse.current != null && Mouse.current.leftButton.wasPressedThisFrame;
#else
            return Input.GetMouseButtonDown(0);
#endif
        }

        public static Vector2 Pointer()
        {
#if ENABLE_INPUT_SYSTEM
            return Mouse.current != null ? Mouse.current.position.ReadValue() : Vector2.zero;
#else
            return (Vector2)Input.mousePosition;
#endif
        }
    }
}
