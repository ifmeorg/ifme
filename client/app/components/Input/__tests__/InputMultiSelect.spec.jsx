// @flow
import React from 'react';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { InputMocks } from 'mocks/InputMocks';
import { InputMultiSelect } from 'components/Input/InputMultiSelect';

describe('InputMultiSelect', () => {
  const {
    id, name, label, checkboxes,
  } = InputMocks.inputMultiSelectProps;

  it('renders correctly when the component is closed', () => {
    render(
      <InputMultiSelect
        name={name}
        id={id}
        checkboxes={checkboxes}
        label={label}
      />,
    );
    expect(screen.getByRole('button', { value: label })).toBeVisible();
    expect(screen.getByTestId('multiSelectCheckboxes')).not.toBeVisible();
  });

  it('renders correctly when the component is opened', async () => {
    render(
      <InputMultiSelect
        name={name}
        id={id}
        label={label}
        checkboxes={checkboxes}
      />,
    );
    await userEvent.click(screen.getByRole('button', { value: label }));
    expect(screen.getByTestId('multiSelectCheckboxes')).toBeVisible();
  });

  const setup = () => {
    render(
      <>
        <InputMultiSelect id={id} label={label} checkboxes={checkboxes} />
        <button type="button">outside</button>
      </>,
    );
    return screen.getByRole('button', { name: new RegExp(label) });
  };

  it('tells assistive technology whether it is open', async () => {
    const button = setup();
    expect(button).toHaveAttribute('aria-expanded', 'false');
    await userEvent.click(button);
    expect(button).toHaveAttribute('aria-expanded', 'true');
    expect(screen.getByRole('group', { name: new RegExp(label) })).toBeVisible();
  });

  it('closes on Escape and returns focus to the button', async () => {
    const button = setup();
    await userEvent.click(button);
    await userEvent.tab();
    await userEvent.keyboard('{Escape}');
    expect(screen.getByTestId('multiSelectCheckboxes')).not.toBeVisible();
    expect(button).toHaveFocus();
  });

  it('closes when focus leaves', async () => {
    const button = setup();
    await userEvent.click(button);
    // two checkboxes, then the button outside
    await userEvent.tab();
    await userEvent.tab();
    expect(screen.getByTestId('multiSelectCheckboxes')).toBeVisible();
    await userEvent.tab();
    expect(screen.getByTestId('multiSelectCheckboxes')).not.toBeVisible();
  });

  it('shows how many options are selected', async () => {
    const button = setup();
    expect(button).toHaveTextContent(`${label} (1)`);
    await userEvent.click(button);
    await userEvent.click(screen.getByText(checkboxes[1].label));
    expect(button).toHaveTextContent(`${label} (2)`);
  });

  it('renders nothing without options', () => {
    render(<InputMultiSelect id={id} label={label} checkboxes={[]} />);
    expect(screen.queryByRole('button')).not.toBeInTheDocument();
  });

  it('moves between options with the arrow keys', async () => {
    const button = setup();
    await userEvent.click(button);
    const [first, second] = screen.getAllByRole('checkbox');
    await userEvent.keyboard('{ArrowDown}');
    expect(first).toHaveFocus();
    await userEvent.keyboard('{ArrowDown}');
    expect(second).toHaveFocus();
    await userEvent.keyboard('{ArrowDown}');
    expect(first).toHaveFocus();
    await userEvent.keyboard('{ArrowUp}');
    expect(second).toHaveFocus();
  });
});
