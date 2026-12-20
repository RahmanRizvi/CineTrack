<?php

namespace Database\Seeders;

use App\Models\Genre;
use App\Models\Movie;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class MovieSeeder extends Seeder
{
    public function run(): void
    {
        $genreMap = Genre::pluck('id', 'name');

        $movies = [
            ['Inception', 2010, 148, 'Christopher Nolan', 'Leonardo DiCaprio, Joseph Gordon-Levitt, Elliot Page, Tom Hardy', ['Sci-Fi', 'Action', 'Thriller'], 'A skilled thief who steals corporate secrets through dream-sharing technology is tasked with planting an idea into the mind of a CEO.'],
            ['Interstellar', 2014, 169, 'Christopher Nolan', 'Matthew McConaughey, Anne Hathaway, Jessica Chastain, Michael Caine', ['Sci-Fi', 'Adventure', 'Drama'], 'A team of explorers travels through a wormhole in space in an attempt to ensure humanity\'s survival as Earth becomes uninhabitable.'],
            ['The Dark Knight', 2008, 152, 'Christopher Nolan', 'Christian Bale, Heath Ledger, Aaron Eckhart, Gary Oldman', ['Action', 'Crime', 'Drama'], 'Batman raises the stakes in his war on crime when the Joker unleashes chaos on Gotham City, testing the hero\'s moral limits.'],
            ['Parasite', 2019, 132, 'Bong Joon-ho', 'Song Kang-ho, Lee Sun-kyun, Cho Yeo-jeong, Choi Woo-shik', ['Thriller', 'Drama', 'Comedy'], 'Greed and class discrimination threaten a newly formed symbiotic relationship between a wealthy family and the destitute Kim clan.'],
            ['Dune: Part Two', 2024, 166, 'Denis Villeneuve', 'Timothée Chalamet, Zendaya, Rebecca Ferguson, Javier Bardem', ['Sci-Fi', 'Adventure', 'Action'], 'Paul Atreides unites with Chani and the Fremen while seeking revenge against the conspirators who destroyed his family.'],
            ['Arrival', 2016, 116, 'Denis Villeneuve', 'Amy Adams, Jeremy Renner, Forest Whitaker', ['Sci-Fi', 'Drama', 'Mystery'], 'A linguist works with the military to communicate with alien lifeforms after twelve mysterious spacecraft appear around the world.'],
            ['Blade Runner 2049', 2017, 164, 'Denis Villeneuve', 'Ryan Gosling, Harrison Ford, Ana de Armas, Robin Wright', ['Sci-Fi', 'Mystery', 'Drama'], 'Young Blade Runner K\'s discovery of a long-buried secret leads him to track down former Blade Runner Rick Deckard.'],
            ['Spirited Away', 2001, 125, 'Hayao Miyazaki', 'Rumi Hiiragi, Miyu Irino, Mari Natsuki', ['Animation', 'Fantasy', 'Adventure'], 'During her family\'s move to the suburbs, a sullen ten-year-old girl wanders into a world ruled by gods, witches, and spirits.'],
            ['Spider-Man: Across the Spider-Verse', 2023, 140, 'Joaquim Dos Santos', 'Shameik Moore, Hailee Steinfeld, Oscar Isaac, Jake Johnson', ['Animation', 'Action', 'Adventure'], 'Miles Morales catapults across the Multiverse, encountering a team of Spider-People charged with protecting its very existence.'],
            ['Whiplash', 2014, 106, 'Damien Chazelle', 'Miles Teller, J.K. Simmons, Melissa Benoist', ['Drama'], 'A promising young drummer enrolls at a cut-throat music conservatory where his dreams of greatness are mentored by an abusive instructor.'],
            ['La La Land', 2016, 128, 'Damien Chazelle', 'Ryan Gosling, Emma Stone, John Legend', ['Romance', 'Drama', 'Comedy'], 'While navigating their careers in Los Angeles, a pianist and an aspiring actress fall in love while attempting to reconcile their aspirations.'],
            ['The Shawshank Redemption', 1994, 142, 'Frank Darabont', 'Tim Robbins, Morgan Freeman, Bob Gunton', ['Drama', 'Crime'], 'Framed for murder, banker Andy Dufresne forms an enduring friendship with fellow inmate Red while finding solace and redemption in prison.'],
            ['The Godfather', 1972, 175, 'Francis Ford Coppola', 'Marlon Brando, Al Pacino, James Caan, Diane Keaton', ['Crime', 'Drama'], 'The aging patriarch of an organized crime dynasty transfers control of his clandestine empire to his reluctant youngest son.'],
            ['Pulp Fiction', 1994, 154, 'Quentin Tarantino', 'John Travolta, Uma Thurman, Samuel L. Jackson, Bruce Willis', ['Crime', 'Drama', 'Thriller'], 'The lives of two mob hitmen, a boxer, a gangster and his wife intertwine in four tales of violence and redemption.'],
            ['The Grand Budapest Hotel', 2014, 99, 'Wes Anderson', 'Ralph Fiennes, Tony Revolori, Saoirse Ronan, Willem Dafoe', ['Comedy', 'Adventure', 'Drama'], 'A legendary concierge at a famous European hotel and his lobby boy become entangled in the theft of a priceless Renaissance painting.'],
            ['Everything Everywhere All at Once', 2022, 139, 'Daniel Kwan & Daniel Scheinert', 'Michelle Yeoh, Ke Huy Quan, Stephanie Hsu, Jamie Lee Curtis', ['Sci-Fi', 'Action', 'Comedy'], 'An exhausted laundromat owner is swept into an insane multiverse adventure where she alone can save existence by connecting with lives she could have led.'],
            ['Oppenheimer', 2023, 180, 'Christopher Nolan', 'Cillian Murphy, Emily Blunt, Matt Damon, Robert Downey Jr.', ['Drama', 'Thriller'], 'The story of American scientist J. Robert Oppenheimer and his pivotal role in the development of the atomic bomb.'],
            ['Get Out', 2017, 104, 'Jordan Peele', 'Daniel Kaluuya, Allison Williams, Bradley Whitford, Catherine Keener', ['Horror', 'Mystery', 'Thriller'], 'A young photographer uncovers a disturbing secret when he meets the family of his girlfriend for a weekend getaway.'],
            ['Knives Out', 2019, 130, 'Rian Johnson', 'Daniel Craig, Ana de Armas, Chris Evans, Jamie Lee Curtis', ['Mystery', 'Comedy', 'Crime'], 'A sharp detective investigates the death of a patriarch of an eccentric, combative family after his eighty-fifth birthday gathering.'],
            ['Mad Max: Fury Road', 2015, 120, 'George Miller', 'Tom Hardy, Charlize Theron, Nicholas Hoult', ['Action', 'Adventure', 'Sci-Fi'], 'In a post-apocalyptic wasteland, a woman rebels against a tyrannical ruler in search for her homeland with the aid of a drifter named Max.'],
            ['The Matrix', 1999, 136, 'Lana & Lilly Wachowski', 'Keanu Reeves, Laurence Fishburne, Carrie-Anne Moss, Hugo Weaving', ['Sci-Fi', 'Action'], 'A computer hacker learns from mysterious rebels about the true nature of his reality and his role in the war against its controllers.'],
            ['The Lord of the Rings: The Fellowship of the Ring', 2001, 178, 'Peter Jackson', 'Elijah Wood, Ian McKellen, Viggo Mortensen, Sean Astin', ['Fantasy', 'Adventure', 'Action'], 'A meek Hobbit from the Shire and eight companions set out on a journey to destroy the powerful One Ring and save Middle-earth.'],
            ['The Lord of the Rings: The Return of the King', 2003, 201, 'Peter Jackson', 'Elijah Wood, Viggo Mortensen, Ian McKellen, Orlando Bloom', ['Fantasy', 'Adventure', 'Drama'], 'Gandalf and Aragorn lead the World of Men against Sauron\'s army to draw his gaze from Frodo and Sam as they approach Mount Doom.'],
            ['Ex Machina', 2014, 108, 'Alex Garland', 'Domhnall Gleeson, Alicia Vikander, Oscar Isaac', ['Sci-Fi', 'Thriller', 'Drama'], 'A young programmer is selected to participate in a ground-breaking experiment evaluating the human qualities of a highly advanced humanoid AI.'],
            ['Shutter Island', 2010, 138, 'Martin Scorsese', 'Leonardo DiCaprio, Mark Ruffalo, Ben Kingsley', ['Mystery', 'Thriller'], 'In 1954, a U.S. Marshal investigates the disappearance of a patient who escaped from a remote hospital for the criminally insane.'],
            ['Goodfellas', 1990, 145, 'Martin Scorsese', 'Robert De Niro, Ray Liotta, Joe Pesci, Lorraine Bracco', ['Crime', 'Drama'], 'The rise and fall of mob associate Henry Hill and his friends over three decades inside the Lucchese crime family.'],
            ['Se7en', 1995, 127, 'David Fincher', 'Brad Pitt, Morgan Freeman, Gwyneth Paltrow, Kevin Spacey', ['Crime', 'Mystery', 'Thriller'], 'Two detectives, a rookie and a veteran, hunt a serial killer who uses the seven deadly sins as his grim motif.'],
            ['Gone Girl', 2014, 149, 'David Fincher', 'Ben Affleck, Rosamund Pike, Neil Patrick Harris', ['Thriller', 'Mystery', 'Drama'], 'With his wife\'s disappearance having become the focus of an intense media circus, a man sees the spotlight turned on him.'],
            ['The Social Network', 2010, 120, 'David Fincher', 'Jesse Eisenberg, Andrew Garfield, Justin Timberlake', ['Drama'], 'As Harvard student Mark Zuckerberg creates the social networking site that would become Facebook, he is sued by two brothers and his co-founder.'],
            ['Her', 2013, 126, 'Spike Jonze', 'Joaquin Phoenix, Amy Adams, Scarlett Johansson, Rooney Mara', ['Romance', 'Sci-Fi', 'Drama'], 'In a near future, a lonely writer develops an unlikely relationship with an operating system designed to meet his every need.'],
            ['Eternal Sunshine of the Spotless Mind', 2004, 108, 'Michel Gondry', 'Jim Carrey, Kate Winslet, Kirsten Dunst, Mark Ruffalo', ['Romance', 'Sci-Fi', 'Drama'], 'When their relationship turns sour, a couple undergoes a medical procedure to have each other erased from their memories forever.'],
            ['Past Lives', 2023, 106, 'Celine Song', 'Greta Lee, Teo Yoo, John Magaro', ['Romance', 'Drama'], 'Nora and Hae Sung, two deeply connected childhood friends, are wrested apart and reunited in New York two decades later.'],
            ['Your Name', 2016, 106, 'Makoto Shinkai', 'Ryunosuke Kamiki, Mone Kamishiraishi', ['Animation', 'Romance', 'Fantasy'], 'Two teenagers share a profound, magical connection upon discovering they are mysteriously swapping bodies across space and time.'],
            ['Coco', 2017, 105, 'Lee Unkrich', 'Anthony Gonzalez, Gael García Bernal, Benjamin Bratt', ['Animation', 'Adventure', 'Fantasy'], 'Aspiring musician Miguel enters the Land of the Dead to find his great-great-grandfather, a legendary singer, and unlock his family\'s history.'],
            ['WALL-E', 2008, 98, 'Andrew Stanton', 'Ben Burtt, Elissa Knight, Jeff Garlin', ['Animation', 'Sci-Fi', 'Adventure'], 'In the distant future, a small waste-collecting robot inadvertently embarks on a space journey that will ultimately decide the fate of mankind.'],
            ['Toy Story', 1995, 81, 'John Lasseter', 'Tom Hanks, Tim Allen, Don Rickles', ['Animation', 'Comedy', 'Adventure'], 'A cowboy doll is profoundly threatened and jealous when a new spaceman action figure supplants him as top toy in a boy\'s bedroom.'],
            ['A Quiet Place', 2018, 90, 'John Krasinski', 'Emily Blunt, John Krasinski, Millicent Simmonds', ['Horror', 'Sci-Fi', 'Thriller'], 'A family struggles for survival in a world where most humans have been killed by blind but noise-sensitive creatures.'],
            ['Hereditary', 2018, 127, 'Ari Aster', 'Toni Collette, Alex Wolff, Milly Shapiro, Gabriel Byrne', ['Horror', 'Mystery', 'Drama'], 'After the family matriarch passes away, a grieving family is haunted by tragic and disturbing occurrences and dark ancestral secrets.'],
            ['The Conjuring', 2013, 112, 'James Wan', 'Vera Farmiga, Patrick Wilson, Lili Taylor', ['Horror', 'Mystery', 'Thriller'], 'Paranormal investigators Ed and Lorraine Warren work to help a family terrorized by a dark presence in their farmhouse.'],
            ['Alien', 1979, 117, 'Ridley Scott', 'Sigourney Weaver, Tom Skerritt, John Hurt, Ian Holm', ['Sci-Fi', 'Horror', 'Thriller'], 'The crew of a commercial spacecraft encounter a deadly lifeform after investigating an unknown transmission on a distant moon.'],
            ['Gladiator', 2000, 155, 'Ridley Scott', 'Russell Crowe, Joaquin Phoenix, Connie Nielsen', ['Action', 'Adventure', 'Drama'], 'A former Roman General sets out to exact vengeance against the corrupt emperor who murdered his family and sent him into slavery.'],
            ['The Martian', 2015, 144, 'Ridley Scott', 'Matt Damon, Jessica Chastain, Kristen Wiig, Jeff Daniels', ['Sci-Fi', 'Adventure', 'Drama'], 'An astronaut becomes stranded on Mars after his team assumes him dead and must rely on his ingenuity to signal Earth and survive.'],
            ['Jurassic Park', 1993, 127, 'Steven Spielberg', 'Sam Neill, Laura Dern, Jeff Goldblum, Richard Attenborough', ['Adventure', 'Sci-Fi', 'Action'], 'A pragmatic paleontologist touring an almost complete theme park on an island is tasked with protecting kids after a power failure releases cloned dinosaurs.'],
            ['Schindler\'s List', 1993, 195, 'Steven Spielberg', 'Liam Neeson, Ralph Fiennes, Ben Kingsley', ['Drama'], 'In German-occupied Poland during World War II, industrialist Oskar Schindler gradually becomes concerned for his workforce after witnessing their persecution.'],
            ['Catch Me If You Can', 2002, 141, 'Steven Spielberg', 'Leonardo DiCaprio, Tom Hanks, Christopher Walken', ['Crime', 'Drama', 'Comedy'], 'Barely twenty-one yet, Frank Abagnale Jr. is a skilled forger posing as a pilot, doctor, and prosecutor while pursued by a determined FBI agent.'],
            ['The Prestige', 2006, 130, 'Christopher Nolan', 'Hugh Jackman, Christian Bale, Scarlett Johansson, Michael Caine', ['Mystery', 'Drama', 'Sci-Fi'], 'After a tragic accident, two stage magicians in 1890s London engage in a battle to create the ultimate illusion while sacrificing everything.'],
            ['Memento', 2000, 113, 'Christopher Nolan', 'Guy Pearce, Carrie-Anne Moss, Joe Pantoliano', ['Mystery', 'Thriller'], 'A man with short-term memory loss attempts to track down his wife\'s killer using Polaroid photographs and tattoos.'],
            ['Prisoners', 2013, 153, 'Denis Villeneuve', 'Hugh Jackman, Jake Gyllenhaal, Viola Davis, Paul Dano', ['Crime', 'Drama', 'Mystery'], 'When two young girls go missing, a desperate father takes matters into his own hands while a methodical detective pursues multiple leads.'],
            ['Sicario', 2015, 121, 'Denis Villeneuve', 'Emily Blunt, Benicio del Toro, Josh Brolin', ['Action', 'Crime', 'Thriller'], 'An idealistic FBI agent is enlisted by a government task force to aid in the escalating war against cartels along the border.'],
            ['The Silence of the Lambs', 1991, 118, 'Jonathan Demme', 'Jodie Foster, Anthony Hopkins, Scott Glenn', ['Crime', 'Thriller', 'Horror'], 'A young FBI cadet must receive the help of an incarcerated and manipulative cannibal killer to catch another serial killer.'],
            ['No Country for Old Men', 2007, 122, 'Joel & Ethan Coen', 'Tommy Lee Jones, Javier Bardem, Josh Brolin', ['Crime', 'Thriller', 'Drama'], 'Violence and mayhem ensue after a hunter stumbles upon a drug deal gone wrong and more than two million dollars in cash near the Rio Grande.'],
            ['Fargo', 1996, 98, 'Joel & Ethan Coen', 'Frances McDormand, William H. Macy, Steve Buscemi', ['Crime', 'Comedy', 'Thriller'], 'A car salesman\'s inept crime scheme falls apart due to his and his henchmen\'s bungling and the persistent police work of a pregnant chief.'],
            ['Superbad', 2007, 113, 'Greg Mottola', 'Jonah Hill, Michael Cera, Christopher Mintz-Plasse, Emma Stone', ['Comedy'], 'Two co-dependent high school seniors are forced to deal with separation anxiety after their plan to stage a graduation party goes awry.'],
            ['Palm Springs', 2020, 90, 'Max Barbakow', 'Andy Samberg, Cristin Milioti, J.K. Simmons', ['Comedy', 'Romance', 'Sci-Fi'], 'Stuck in a time loop at a destination wedding in Palm Springs, two guests develop a budding romance while living the same day endlessly.'],
            ['The Truman Show', 1998, 103, 'Peter Weir', 'Jim Carrey, Ed Harris, Laura Linney', ['Comedy', 'Drama', 'Sci-Fi'], 'An insurance salesman discovers his whole life is actually a massive twenty-four-hour reality TV show broadcast to the world.'],
            ['Dead Poets Society', 1989, 128, 'Peter Weir', 'Robin Williams, Robert Sean Leonard, Ethan Hawke', ['Drama'], 'Maverick English teacher John Keating uses poetry to embolden his boarding school students to seize the day and discover their own voices.'],
            ['Poor Things', 2023, 141, 'Yorgos Lanthimos', 'Emma Stone, Mark Ruffalo, Willem Dafoe', ['Sci-Fi', 'Comedy', 'Romance'], 'Brought back to life by an unorthodox scientist, Bella Baxter runs off on a whirlwind adventure across continents in search of freedom.'],
            ['Anatomy of a Fall', 2023, 151, 'Justine Triet', 'Sandra Hüller, Swann Arlaud, Milo Machado Graner', ['Drama', 'Mystery', 'Thriller'], 'A woman is suspected of murder after her husband\'s death, and their blind son faces a moral dilemma as the main witness in court.'],
            ['Top Gun: Maverick', 2022, 130, 'Joseph Kosinski', 'Tom Cruise, Miles Teller, Jennifer Connelly, Jon Hamm', ['Action', 'Drama'], 'After thirty years as one of the Navy\'s top aviators, Maverick trains a detachment of graduates for a specialized mission unlike any before.'],
            ['The Banshees of Inisherin', 2022, 114, 'Martin McDonagh', 'Colin Farrell, Brendan Gleeson, Kerry Condon, Barry Keoghan', ['Drama', 'Comedy'], 'Two lifelong friends on a remote Irish island find themselves at an impasse when one abruptly ends their relationship, with alarming consequences.'],
        ];

        $postersPath = database_path('seeders/data/movie_posters.json');
        $posterMap = file_exists($postersPath)
            ? (json_decode(file_get_contents($postersPath), true) ?: [])
            : [];

        foreach ($movies as $idx => [$title, $year, $runtime, $director, $cast, $genres, $synopsis]) {
            $slug = Str::slug($title.'-'.$year);
            $posterUrl = $posterMap[$slug] ?? null;
            $movie = Movie::updateOrCreate(
                ['slug' => $slug],
                [
                    'title' => $title,
                    'synopsis' => $synopsis,
                    'release_year' => $year,
                    'runtime_minutes' => $runtime,
                    'director' => $director,
                    'cast_summary' => $cast,
                    'poster_url' => $posterUrl,
                    'backdrop_url' => $posterUrl,
                ],
            );

            $genreIds = collect($genres)
                ->map(fn ($name) => $genreMap[$name] ?? null)
                ->filter()
                ->values()
                ->all();

            $movie->genres()->sync($genreIds);
        }
    }
}
