///|
using @react {
  type Context,
  createElement,
  component,
  fragment,
  provider,
  useEffect,
  useState,
  useCallback,
  useContext,
  useReducer,
  createContext,
}

///|
using @react_router {router_provider}

///|
using @js {log, identity, run_async}

///|
using @react_element {
  h1,
  h2,
  hr,
  ul,
  li,
  button,
  form,
  input,
  div,
  textarea,
  svg,
  circle,
  rect,
  line,
  text,
}

///|
extern "js" fn react_fragment_symbol() -> @js.Any =
  #| () => Symbol.for("react.fragment")

///|
// npm_typed 0.1.18 forwards a single child directly to React. Group sibling
// nodes in a fragment whose children cross the JS boundary as a FixedArray.
fn js_children(children : Array[&@react.ReactNode]) -> Array[&@react.ReactNode] {
  let props = @js.new_object()
  let values = FixedArray::makei(children.length(), i => {
    children[i].to_react_node()
  })
  props["children"] = @js.any(values)
  [
    @react.createElementWithKey(
      react_fragment_symbol(),
      props,
      None,
      children_count=children.length(),
    ),
  ]
}

///|
struct MyContextProps {
  v : String
}

///|
struct ItemViewProps {
  name : String
}

///|
fn item_view(props : ItemViewProps) -> @react.Element {
  createElement(
    "div",
    style={ "padding": "5px", "borderBottom": "1px solid #ccc" },
    [props.name],
  )
}

///|
let myctx : Ref[Context[MyContextProps]?] = { val: None, }

///|
fn init_myctx() -> Unit {
  myctx.val = Some(createContext(None))
}

///|
fn use_myctx() -> MyContextProps {
  useContext(myctx.val.unwrap())
}

///|
fn ctx_consumer(_ : Unit) -> @react.Element {
  let ctx_value = use_myctx()
  createElement("div", props={ "className": "context-value" |> @js.any }, [
    "Context value: \{ctx_value.v}",
  ])
}

///|
fn async_counter(_ : Unit) -> @react.Element {
  let (count, dispatch, is_pending) = @react.useActionState(
    fn(state : Int32, action : CounterAction) -> Int32 {
      match action {
        CounterAction::Increment => state + 1
      }
    },
    0,
  )
  let on_click = useCallback(
    _ => {
      run_async(async fn() noraise {
        @async.sleep(500)
        @react.startTransition(() => dispatch(CounterAction::Increment))
      })
    },
    [count |> identity],
  )
  let suffix = if is_pending { " (Updating...)" } else { "" }
  button(on_click~, ["Async Count: \{count}\{suffix}"])
}

///|
priv struct AppProps {
  x : Int32
  items : Array[String]
}

///|
fn app(props : AppProps) -> @react.Element {
  let (cnt, set_cnt) = useState(props.x)
  let textarea_ref : @react.ReactRef[@dom.HTMLTextAreaElement] = @react.useRef(
    None,
  )
  let handler = useCallback(_ => set_cnt(cnt + 1), [cnt |> @js.any])
  useEffect(
    () => {
      println("mounted with x = \{props.x}")
      () => println("unmounted")
    },
    [cnt |> identity, textarea_ref |> identity],
  )
  useEffect(
    () => {
      run_async(async fn() noraise {
        @async.sleep(300)
        if textarea_ref.get_current() is Some(textarea) {
          textarea.as_html_element().focus()
        }
        println("Starting async operation...")
      })
      () => println("Component unmounted")
    },
    [],
  )
  let (input_text, set_text) = useState("")
  let on_change : @dom.ChangeEventHandler = useCallback(
    ev => {
      let target : @dom.HTMLTextAreaElement = identity(ev.target())
      let value : String = target.value
      set_text(value)
      println("Textarea changed: \{value}")
    },
    [input_text |> identity],
  )
  provider(
    myctx.val.unwrap(),
    value={ v: "xxx", },
    js_children([
      h1(["Hello, Moonbit React!"]),
      div(
        id="foo",
        class="foo bar",
        style={ "border": "1px solid black", "padding": "10px" },
        on_click=handler,
        js_children([
          h2(["Counter: \{cnt}"]),
          "x = \{cnt}",
          fragment([createElement("h1", ["xxx"])]),
          div(
            id="textarea-container",
            js_children([
              textarea(
                id="my-textarea",
                on_change~,
                props={
                  let obj = @js.new_object()
                  obj["rows"] = 4 |> identity
                  obj["cols"] = 40 |> identity
                  obj
                },
                ref_=textarea_ref,
                value=input_text,
                [],
              ),
              div(class="textarea-value", ["Textarea value: \{input_text}"]),
            ]),
          ),
          ul(
            js_children(
              props.items.mapi((idx, item) => {
                li(key=idx.to_string(), [
                  component(item_view, { name: item, }, key=idx.to_string()),
                ])
              }),
            ),
          ),
          component(ctx_consumer, ()),
          component(counter, ()),
          component(async_counter, ()),
          hr(),
          form(
            style={ "marginTop": "10px" },
            action=form => {
              log(form |> identity)
              let v : String = form.get("username") |> identity
              println("Username: \{v}")
            },
            js_children([
              input(type_="text", name="username"),
              input(type_="submit", value="Submit"),
            ]),
          ),
          svg(
            width=500,
            height=100,
            js_children([
              circle(
                cx=50,
                cy=50,
                r=40,
                stroke="black",
                stroke_width=3,
                fill="red",
              ),
              rect(
                x=120,
                y=10,
                width=80,
                height=80,
                stroke="blue",
                stroke_width=3,
                fill="green",
              ),
              text(x=100, y=30, dx="50%", dy="50%", ["Hello, SVG Text!"]),
              line(x1=220, y1=10, x2=300, y2=90, stroke="black", stroke_width=2),
            ]),
          ),
        ]),
      ),
    ]),
  )
}

///|
extern "js" fn create_browser_router_ffi(
  routes : FixedArray[@js.Any],
) -> @react_router.Router =
  #| routes => globalThis.__ReactRouterApi.createBrowserRouter(routes)

///|
fn create_app_router(
  routes : Array[@react_router.Route],
) -> @react_router.Router {
  create_browser_router_ffi(
    FixedArray::from_array(routes.map(route => route.as_any())),
  )
}

///|
async fn main {
  @react_router.init_global()
  guard @dom.document().querySelector("#app") is Some(app_root) else { return }
  init_myctx()
  let index = (_props : @react_router.RouteProps) => {
    component(app, { x: 42, items: ["Item 1", "Item 2", "Item 3"], })
  }
  let router = create_app_router([
    Component(path="/", component=index),
    Element(
      path="/about",
      element=createElement(
        "div",
        js_children(["About page", @react_router.link(to="/", ["Go to Top"])]),
      ),
    ),
  ])
  @react_dom_client.createRoot(app_root).render(router_provider(router))
}
