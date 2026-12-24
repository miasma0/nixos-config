{
  outputs = _: {
    lib.identity = throw "Build with: --override-input private path:/etc/private";
  };
}
