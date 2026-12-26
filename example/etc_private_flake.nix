{
  outputs = _: {
    lib.identity = {
      username = "USER HERE";
      hostname = "HOSTNAME HERE";
      machine = "LAPTOP / DESKTOP HERE";          # new: picks the folder under hosts/
      syncthing.phone = "DEVICE ID HERE";
      git = {
        name = "NAME HERE";
        email = "EMAIL HERE";
      };
    };
  };
}
