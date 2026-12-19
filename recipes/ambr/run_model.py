import ambr as am
import ambr.mesa as mesa


class Walker(am.Agent):
    def step(self):
        self.x += 1


class Walk(am.Model):
    def setup(self):
        self.add_agents(100, agent_class=Walker, x=0)

    def step(self):
        self.agents.step()


model = Walk({"steps": 3, "seed": 1, "show_progress": False})
model.run()
assert model.agents_df["x"].to_list() == [3] * 100


class Neighbours(am.Model):
    def setup(self):
        self.add_agents(4, price=[1.0, 2.0, 3.0, 4.0])
        self.prices = am.Memory(self, "prices", window=2)
        self.network = am.Network(self, [0, 1, 2], [1, 2, 3])

    def step(self):
        self.prices.push("price")
        self.agents.price = self.network.sum("price")


model = Neighbours({"steps": 2, "seed": 1, "show_progress": False})
model.run()
assert model.agents_df["price"].to_list() == [4.0, 8.0, 7.0, 6.0]
assert model.prices.last().tolist() == [2.0, 4.0, 6.0, 3.0]
assert model.prices.count().tolist() == [2, 2, 2, 2]


class Counter(mesa.Agent):
    def step(self):
        self.count = getattr(self, "count", 0) + 1


class CounterModel(mesa.Model):
    def __init__(self, n=10, rng=1):
        super().__init__(rng=rng)
        Counter.create_agents(self, n)

    def step(self):
        self.agents.do("step")


mesa_model = CounterModel()
mesa_model.run_for(2)
assert len(mesa_model.agents) == 10
assert mesa_model.steps == 2
