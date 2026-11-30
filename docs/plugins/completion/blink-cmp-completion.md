# Stage 10: Practical Blink Completion Exercises

## Overview

The goal of this stage is to become comfortable with manual completion, candidate navigation, acceptance, dismissal, documentation, and snippet placeholder navigation.

Use a temporary Lua file so you can experiment without affecting your project configuration.

These exercises assume that Blink completion and `friendly-snippets` are installed and configured, and that the mappings described below are active.

## 1. Manually open completion with `Ctrl-Space`

**Level:** Beginner

**Objective:** Learn to request completion instead of waiting for automatic suggestions.

Start by typing:

```lua
local user_name = "Binahf"
local user_email = "binahf@example.com"
local user_role = "developer"
```

Create a new line and type:

```lua
local user_
```

Follow these steps:

1. Stop typing.
2. Press `Ctrl-Space`.
3. Observe the completion menu.
4. Examine the available candidates.
5. Press `Ctrl-e` to close the menu.

**Expected result:** The completion menu opens when explicitly requested.

Repeat the exercise with:

```lua
vim.
```

Notice how completion can provide suggestions from the LSP when an appropriate language server is available.

## 2. Navigate candidates with `Ctrl-n` and `Ctrl-p`

**Level:** Beginner

**Objective:** Learn to move through completion candidates without accepting them.

Type:

```lua
local customer = {
  name = "Ama",
  email = "ama@example.com",
  address = "Accra",
  phone = "0240000000",
}

customer.
```

Follow these steps:

1. Press `Ctrl-Space`.
2. Press `Ctrl-n` several times.
3. Observe how the selected candidate changes.
4. Press `Ctrl-p` to move backward.
5. Move between candidates without accepting anything.

**Expected result:**

- `Ctrl-n` selects the next candidate.
- `Ctrl-p` selects the previous candidate.
- The completion menu remains available while navigating.

## 3. Accept completion with `Enter`

**Level:** Beginner

**Objective:** Learn to insert a selected completion candidate.

Type:

```lua
local framework = {}
framework.
```

Follow these steps:

1. Press `Ctrl-Space`.
2. Navigate using `Ctrl-n` and `Ctrl-p`.
3. Select a candidate.
4. Press `Enter`.
5. Inspect the inserted text.

Repeat with:

```lua
local message = string.
```

**Expected result:** Pressing `Enter` accepts the selected completion candidate.

If no candidate is selected, check how the installed Blink configuration handles acceptance before assuming that `Enter` inserts a completion.

## 4. Dismiss completion with `Ctrl-e`

**Level:** Beginner

**Objective:** Close the completion menu without accepting a candidate.

Type:

```lua
local application = {}
application.
```

Follow these steps:

1. Press `Ctrl-Space`.
2. Navigate through several candidates.
3. Press `Ctrl-e`.
4. Confirm that the menu disappears.
5. Continue typing.

**Expected result:** The completion menu closes without inserting the selected candidate.

## 5. Explore documentation with `Ctrl-Space`

**Level:** Intermediate

Your mapping contains three Blink actions:

```lua
["<C-Space>"] = {
  "show",
  "show_documentation",
  "hide_documentation",
},
```

**Objective:** Understand how the mapping interacts with completion and documentation windows.

Follow these steps:

1. Open completion with `Ctrl-Space`.
2. Select a candidate that provides documentation.
3. Press `Ctrl-Space` again.
4. Observe whether the documentation window appears.
5. Press `Ctrl-Space` again and observe the result.

**Expected result:** Become familiar with the documentation actions associated with the mapping.

This is an action sequence assigned to one key mapping, not three independent key mappings. Its behavior depends on Blink's action handling and the current completion state.

Do not assume that every key press will always produce the same result. Confirm the behavior against the installed Blink configuration.

## 6. Expand snippets with `Tab`

**Level:** Intermediate

**Objective:** Learn how snippet expansion and placeholder navigation work together.

Open a Lua file and type:

```lua
local function
```

Follow these steps:

1. Press `Ctrl-Space`.
2. Look for a function snippet provided by `friendly-snippets`.
3. Select a suitable snippet.
4. Press `Enter` to expand it.
5. Use `Tab` to move to the next placeholder.
6. Fill in each placeholder.

**Expected result:** The snippet expands, and `Tab` moves through its editable placeholders.

If no snippet appears, try searching for a snippet using a keyword such as:

- `function`
- `if`
- `for`

Snippet availability depends on the installed snippet definitions and the completion context.

## 7. Navigate backward with `Shift-Tab`

**Level:** Intermediate

**Objective:** Move backward through snippet placeholders.

Use a snippet with at least three placeholders.

For example, after expanding a function snippet, you might have:

```lua
local function calculate_total(price, quantity)
  return price * quantity
end
```

Follow these steps:

1. Fill in the first placeholder.
2. Press `Tab` to move forward.
3. Fill in the next placeholder.
4. Press `Tab` again.
5. Press `Shift-Tab` to return to the previous placeholder.
6. Modify its value.

**Expected result:** `Shift-Tab` moves backward through the snippet placeholders.

The exact placeholder sequence depends on the expanded snippet definition.

## 8. Combined practical challenge

**Level:** Practice challenge

Build the following small Lua module using completion and snippets.

Start with:

```lua
local M = {}

M.users = {}

function M.add_user(name, email)
  -- Implement this function.
end

function M.get_user(name)
  -- Implement this function.
end

return M
```

Complete these tasks:

- Use `Ctrl-Space` to request completion for `vim.`.
- Navigate candidates using `Ctrl-n` and `Ctrl-p`.
- Accept a candidate using `Enter`.
- Open another completion menu and dismiss it with `Ctrl-e`.
- Find and expand a function snippet.
- Use `Tab` to navigate forward through placeholders.
- Use `Shift-Tab` to navigate backward.
- Complete the module without relying on automatic completion popups.

The objective is to combine the individual mappings into a practical editing workflow.

## 9. Keymap mastery checklist

Track your progress through the nine practice objectives.

{@body const tasks = ["I can manually open completion using Ctrl-Space.","I can navigate candidates using Ctrl-n and Ctrl-p.","I can accept a candidate using Enter.","I can dismiss completion using Ctrl-e.","I understand the documentation actions.","I can find and expand friendly-snippets definitions.","I can move forward through placeholders using Tab.","I can move backward through placeholders using Shift-Tab.","I can complete a small Lua module using these mappings."]}
{@body const [completed, setCompleted] = DIL.useState([])}
<box border radius="lg" padding={3} gap={3}>
  <row align="center" justify="between">
    **Stage 10 practice progress**
    <title size="xl" color="default" tabularNums>{completed.length}/9</title>
  </row>
  <box background="surface-tertiary" height="8px" radius="full" clip>
    <box height="8px" radius="full" background="surface-inverted" width={`${completed.length / tasks.length * 100}%`} />
  </box>
  {#each tasks as task, index}
    <checkbox key={index} checked={completed.includes(index)} onChange={(checked) => setCompleted(current => checked ? [...current, index] : current.filter(item => item !== index))}>{task}</checkbox>
  {/each}
  <row justify="end">
    <button size="sm" color="secondary" variant="outline" onClick={() => setCompleted([])} disabled={completed.length === 0}>Reset practice checklist</button>
  </row>
</box>

## Recommended practice order

Complete exercises 1–4 first. Then move to snippet exercises 6–7.

This separates completion-menu mastery from snippet-navigation mastery, making it easier to identify which mapping needs troubleshooting.

Once the individual exercises are comfortable, complete the combined challenge in Section 8 without relying on automatic completion popups.
