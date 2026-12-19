# stack_sampler_target.py : two threads that spin in known Python call chains; ends by itself after 30 seconds.
import threading, time
end = time.time() + 30
def leaf_spin():
    n = 0
    while time.time() < end:
        n += 1
def middle_call():
    leaf_spin()
def outer_call():
    middle_call()
class Worker:
    def run_héllo(self):
        while time.time() < end:
            pass
threading.Thread(target=Worker().run_héllo, daemon=True).start()
outer_call()
