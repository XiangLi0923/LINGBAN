using System;
using System.Threading;
static class PublicWeather {
    static int Main(){
        // Fixed test city. No location service, account, or user's preferences.
        var sample=Network.Weather("北京",CancellationToken.None);
        Console.WriteLine(sample.Ok?"PASS public city and Open-Meteo response":sample.Note);
        return sample.Ok?0:1;
    }
}
