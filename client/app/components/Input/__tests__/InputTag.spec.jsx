// @flow
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { InputMocks } from 'mocks/InputMocks';

const { inputTagProps, createInput } = InputMocks;
const getComponent = (extraProps = {}) => createInput(inputTagProps, extraProps);
// baseline for most tests
const component = getComponent();
const { checkboxes } = inputTagProps;

function setup(jsx) {
  return {
    user: userEvent.setup(),
    ...render(jsx),
  };
}

describe('InputTag', () => {
  it('renders input correctly', () => {
    render(component);

    const combobox = screen.getByRole('combobox');
    const listbox = screen.getByRole('listbox');

    expect(combobox).toBeInTheDocument();
    expect(listbox).toBeInTheDocument();
  });

  it('toggles menu options correctly', async () => {
    const { user } = setup(component);
    const input = screen.getByRole('combobox');
    expect(screen.queryByRole('option')).not.toBeInTheDocument();
    // toggle options by focusing on input
    await user.click(input);
    // the already selected option is not suggested
    expect(screen.getAllByRole('option')).toHaveLength(1);
  });

  it('un-check existing value', async () => {
    const [{ label: labelOne }] = checkboxes;
    const { user } = setup(component);

    const queryOptions = { name: labelOne };
    // toggle off the target option's checkbox, so we can test re-selecting it below
    let checkbox = screen.getByRole('checkbox', queryOptions);
    expect(checkbox).toBeInTheDocument();
    await user.click(checkbox);
    // after toggling it, the checkbox should disappear
    checkbox = screen.queryByRole('checkbox', queryOptions);
    expect(checkbox).not.toBeInTheDocument();
  });

  it('type in value and select it', async () => {
    const [{ label: labelOne }] = checkboxes;
    const { user } = setup(component);

    const queryOptions = { name: labelOne };
    let checkbox = screen.getByRole('checkbox', queryOptions);
    // un-check selected value so we can re-select it
    await user.click(checkbox);
    // at this point the checkbox for the option should not be visible
    expect(checkbox).not.toBeInTheDocument();

    // simulate searching for an option
    const input = screen.getByRole('combobox');
    await user.type(input, 'One');
    // after selecting the option, its associated checkbox should exist
    const option = screen.getByRole('option', queryOptions);
    await user.click(option);

    checkbox = screen.getByRole('checkbox', queryOptions);
    expect(checkbox).toBeInTheDocument();
  });

  it('selects a value with keydown without specifying text', async () => {
    const [{ label: labelOne }] = checkboxes;
    const { user } = setup(component);

    const input = screen.getByRole('combobox');

    const queryOptions = { name: labelOne };
    const checkbox = screen.getByRole('checkbox', queryOptions);
    // unselect checkbox for the test first
    await user.click(checkbox);
    expect(
      screen.queryByRole('checkbox', queryOptions),
    ).not.toBeInTheDocument();

    // focus the input so the menu opens and highlights the first item
    await user.tab();
    expect(input).toHaveFocus();
    // expect first item to be highlighted, so it can be selected
    expect(screen.getByRole('option', queryOptions)).toHaveAttribute(
      'aria-selected',
      'true',
    );

    await user.keyboard('{Enter}');
    expect(screen.getByRole('checkbox', queryOptions)).toBeInTheDocument();
  });

  it('does not select value if no match exists and calls onChange prop if defined', async () => {
    const onChange = jest.fn();
    const { user } = setup(getComponent({ onChange }));

    const input = screen.getByRole('combobox');
    // unselect selected checkbox value first
    await user.click(screen.getByRole('checkbox'));
    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument();

    await user.click(input);
    await user.type(input, 'Three');
    expect(screen.queryByRole('option')).not.toBeInTheDocument();

    await user.type(input, '{enter}');

    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument();
    expect(onChange).toHaveBeenCalledWith(
      expect.objectContaining({
        label: 'Three',
      }),
    );
  });

  it('has an accessible name', () => {
    render(component);
    expect(
      screen.getByRole('combobox', { name: inputTagProps.label }),
    ).toBeInTheDocument();
  });

  it('does not create a tag that is already selected', async () => {
    const onChange = jest.fn();
    const { user } = setup(getComponent({ onChange }));
    const input = screen.getByRole('combobox');

    await user.type(input, `${checkboxes[0].label}{enter}`);
    await user.clear(input);
    // select the remaining option, then press enter with nothing left
    await user.keyboard('{ArrowDown}');
    await user.click(
      screen.getByRole('option', { name: checkboxes[1].label }),
    );
    await user.keyboard('{Enter}');

    expect(onChange).not.toHaveBeenCalled();
  });

  it('keeps focus nearby when a tag is removed by keyboard', async () => {
    const { user } = setup(component);
    const input = screen.getByRole('combobox');
    // select the second option so there are two tags to remove
    await user.click(input);
    await user.click(screen.getByRole('option'));
    await user.tab();
    const [first, second] = screen.getAllByRole('checkbox');
    expect(first).toHaveFocus();

    await user.keyboard(' ');
    expect(second).toHaveFocus();
    await user.keyboard(' ');
    expect(input).toHaveFocus();
  });

  it('says when nothing matches', async () => {
    const { user } = setup(component);
    await user.type(screen.getByRole('combobox'), 'zzz');
    expect(screen.getByText('No matches')).toBeInTheDocument();
  });

  it('focuses the text box when its label is clicked', async () => {
    const { user } = setup(component);
    await user.click(screen.getByText(inputTagProps.label));
    expect(screen.getByRole('combobox')).toHaveFocus();
  });

  it('does not focus the text box when its accordion header is clicked', async () => {
    const { user } = setup(getComponent({ accordion: true }));
    await user.click(screen.getByText(inputTagProps.label));
    expect(screen.getByRole('combobox')).not.toHaveFocus();
  });
});
