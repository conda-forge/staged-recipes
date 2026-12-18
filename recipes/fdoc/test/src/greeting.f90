module greeting
!! Greetings.
implicit none
private
public :: greet

contains

!> Print a greeting.
subroutine greet(name)
    character(len=*), intent(in) :: name    !! whom to greet

    call say('Hello, '//name)
end subroutine greet

!> Print a line.
subroutine say(text)
    character(len=*), intent(in) :: text    !! the line

    print '(a)', text
end subroutine say

end module greeting
