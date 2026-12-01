///|
using @testing_library_react {render, fireEvent, screen, expect, setup_matchers}

///|
using @global_jsdom {register}

///|
test "increment by click" {
  register()
  setup_matchers()
  defer @testing_library_react.cleanup()
  render(component(counter, ())) |> ignore
  let scr = screen()
  let fire = fireEvent()
  let button = scr.getByText("Count: 0")
  let _ = expect(button)..toBeInTheDocument()..toHaveTextContent("Count: 0")
  fire.click(button) |> ignore
  let incremented = scr.getByText("Count: 1")
  let _ = expect(incremented)
    ..toBeInTheDocument()
    ..toHaveTextContent("Count: 1")
}

///|
async test "renders the main route with React children" {
  register()
  setup_matchers()
  defer @testing_library_react.cleanup()
  @react_router.init_global()
  init_myctx()
  let router = create_app_router([
    Component(path="/", component=_ => {
      component(app, { x: 42, items: ["Item 1", "Item 2"], })
    }),
  ])
  render(router_provider(router)) |> ignore
  let scr = screen()
  let _ = expect(scr.getByText("Hello, Moonbit React!")).toBeInTheDocument()
  let _ = expect(scr.getByText("Item 2")).toBeInTheDocument()
  let _ = expect(scr.getByText("Context value: xxx")).toBeInTheDocument()
}
