module greet_mod
  implicit none
contains
  subroutine greet()
    print '(a)', 'hello from fcm make'
  end subroutine greet
end module greet_mod
