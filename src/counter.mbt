///|
enum CounterAction {
  Increment
}

///|
pub fn counter(_ : Unit) -> @react.Element {
  let (count, dispatch) = useReducer(
    (state : Int32, action : CounterAction) => {
      match action {
        CounterAction::Increment => state + 1
      }
    },
    0,
  )
  let on_click = useCallback(
    _ => {
      dispatch(CounterAction::Increment)
      println("Counter clicked: \{count + 1}")
    },
    [count |> identity],
  )
  @react_element.button(on_click~, ["Count: \{count}"])
}
