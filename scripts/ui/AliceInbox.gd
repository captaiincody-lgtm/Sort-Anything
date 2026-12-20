extends RefCounted

const EMAILS: Array[Dictionary] = [
	{
		"id":"truck", "from":"Dad <dad@roadmail.net>", "date":"Today, 9:38 PM",
		"subject":"Track three, twice",
		"body":"Al,\n\nYou put Porch Light on that driving CD twice. Once after the loud one and again at the end. Thought the player was skipping until I saw your little pencil arrows on the sleeve.\n\nI played it both times.\n\nShould be back Saturday before breakfast. I'll make the pancakes if you're still willing to perform the delicate operation of getting every single blueberry onto just your half.\n\nLove you,\nDad\n\nP.S. The moth you drew on my map made it all the way to Ohio."
	},
	{
		"id":"print", "from":"June Park <june@inkwell.art>", "date":"Today, 5:06 PM",
		"subject":"We kept the crooked window",
		"body":"Alice,\n\nYour print is up by the studio door. Three people have asked why the house has one yellow window when everything else is black ink.\n\nI told them to come to the show and ask you. You can use the answer you gave me when you were cleaning the rollers.\n\n“Someone has to be awake for the cat.”\n\nWe still need a title by Friday. You can absolutely bring your own music this time.\n\nMs. Park"
	},
	{
		"id": "jack_2",
		"from": "Jack Morales <jack.m@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Today, 1:42 PM",
		"subject": "Re: Did you hear back yet??",
		"body": "Hey Alice,\n\nA bunch of people on campus said Blackwood sent out the Fall decision batch this morning — did you get yours yet?? Keeping my fingers crossed so hard over here.\n\nSeriously though, no pressure at all on where you end up picking. I know you applied to some awesome places and you should go wherever feels right for you. Just figured I'd say... if you do end up coming to Blackwood, there's this tiny vinyl & coffee place two blocks off campus I've been saving to show you, and a quiet spot on the library terrace with the best sunset view.\n\nHonestly I'd just be really, really glad to see your face again. Let me know when you get a minute!\n\n- Jack",
	},
	{
		"id": "blackwood_accept",
		"from": "Office of Admissions <admissions@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Today, 9:14 AM",
		"subject": "Congratulations, Alice! Welcome to Blackwood State University",
		"body": "Dear Alice,\n\nOn behalf of the Admissions Committee, it is our pleasure to offer you admission to Blackwood State University for the upcoming Fall semester!\n\nYour portfolio, essays, and academic record stood out to our reviewers. We believe your creativity and thoughtful perspective will thrive on our campus.\n\nPlease review your admitted student checklist in your portal and confirm your enrollment decision by May 1st.\n\nCongratulations again — we can't wait to welcome you to Blackwood!\n\nWarm regards,\nDean Rebecca Lin\nOffice of Undergraduate Admissions\nBlackwood State University",
	},
	{
		"id": "ravencrest_accept",
		"from": "Ravencrest University <admissions@ravencrest.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Yesterday, 4:05 PM",
		"subject": "Offer of Admission — Ravencrest University Class of Fall",
		"body": "Dear Alice,\n\nCongratulations! We are delighted to inform you that you have been accepted to Ravencrest University for the upcoming academic year.\n\nIn recognition of your strong application and visual arts submission, you have also been awarded the Ravencrest Creative Merit Scholarship ($4,500/year, renewable).\n\nTake your time exploring your options — we would be thrilled to have you join our community this Fall.\n\nBest wishes,\nRavencrest University Admissions",
	},
	{
		"id":"hold", "from":"Needle & Thread Records <shop@needle.test>", "date":"Yesterday, 12:31 PM",
		"subject":"Your very specific standing order",
		"body":"Hey Alice,\n\nFound the first pressing with the pink misprint. Sleeve has a coffee ring and somebody wrote LUCY in enormous letters across the back. Disc sounds beautiful.\n\nYou said to call dibs on anything with a previous life, so it's under the counter till Saturday. I put a clean copy next to it in case you've suddenly become sensible.\n\nSal"
	},
	{
		"id":"letter", "from":"Jack Morales <jack.m@blackwood.edu>", "date":"2 days ago",
		"subject":"Re: campus radio",
		"body":"Al,\n\nThey played Cherry Static. At midnight. On the metal hour. I had to read your dedication exactly the way you sent it.\n\n“For the girl in the library who takes her headphones off to turn the page.”\n\nShe called in, Alice. Apparently she's a regular. She wants to know if you have any more like that one.\n\nJack"
	},
	{
		"id":"cat", "from":"Mika <mika@batmail.test>", "date":"3 days ago",
		"subject":"a formal complaint",
		"body":"you said you were teaching me to sew a button back on. it is now 1 am and i've made a tiny waistcoat for a stuffed bat.\n\nplease send the pattern for the trousers.\n\nalso you left your sketchbook here. i didn't peek. the drawing of the lady at the bus stop fell out on its own and i put it back where it was.\n\nm"
	},
	{
		"id": "jack_1",
		"from": "Jack Morales <jack.m@blackwood.edu>",
		"to": "alice.v@gothmail.net",
		"date": "4 days ago",
		"subject": "Blackwood update + how are you?",
		"body": "Hey Al,\n\nSorry it took me a few days to write back, midterms were brutal this week. I'm finally surviving on iced coffee and sheer stubbornness.\n\nI honestly love it here at Blackwood way more than I expected. My dorm hallway is full of weird art majors, the late-night campus radio actually plays decent punk and metal, and nobody even blinks if you wear all black to an 8 AM lecture.\n\nStill feels kinda weird walking around campus without you roasting everyone's outfits beside me though. I really miss hanging out with you, Alice. Hope senior year isn't driving you too crazy.\n\nWrite back whenever you're free!\n- Jack",
	},
	{
		"id": "northshore_status",
		"from": "Northshore College <apply@northshore.edu>",
		"to": "alice.v@gothmail.net",
		"date": "Last week",
		"subject": "Your Northshore College Application Status",
		"body": "Dear Alice,\n\nThank you for applying to Northshore College. Due to a record number of applications this year, we have placed your application on our Spring Priority Waitlist.\n\nIf you wish to remain on the waitlist, please reply via your student portal within 14 days.\n\nSincerely,\nNorthshore College Admissions",
	},
]

# Sender 0 is Alice, 1 is the contact. Handles are also stable save keys.
const CHATS := [
	{
		"handle":"xX_RavenDark_Xx", "name":"Raven", "status":"Velvet Crypt at midnight",
		"lines":[
			[1,"forty minutes of my mom explaining how my eyeliner is affecting my grades"],
			[0,"try doing one eye. see if your math grade goes up half a point"],
			[1,"WAIT. velvet crypt just posted the track list for crimson lace"],
			[0,"i saw. you still coming over at midnight?"],
			[1,"yeah. can i see the cover you drew for lacewing yet?"],
			[0,"the moth has six legs now. i was two short for about a week"],
			[1,"please tell me you did the little boots on all six"],
			[0,"lace ups. took longer than the wings."],
			[1,"ok important question. episode 14 of obsidian seraph. have you seen it?"]
		],
		"choices":[["i rewound the train scene four times","the empty seat?? i'm still upset"],["no spoilers. bring tissues.","and the boots. the moth needs to meet its mother"]]
	},
	{
		"handle":"Mika_BatWings", "name":"Mika", "status":"my essay has a title now",
		"lines":[
			[1,"six pages. two weeks before finals. mr henderson is a menace"],
			[0,"i got as far as picking a font"],
			[1,"are we still hitting the mall saturday? need safety pins and gloves"],
			[0,"yes. i have a date with a very battered record"],
			[1,"you know they sell new ones right"],
			[0,"the last one had somebody's prom photo tucked inside. she had the exact same dress as my mom."],
			[1,"so thats why you keep that photo in your wallet!"],
			[0,"i like taking her places"],
			[1,"where are we taking her for lunch?"]
		],
		"choices":[["fries in the photo booth","four generations of grease on that curtain. perfect"],["downstairs. pretzel guy knows my order.","no salt, extra mustard. i know it too <3"]]
	},
	{
		"handle":"Skull_Ribbon99", "name":"Chloe", "status":"grounded again :/",
		"lines":[
			[1,"dad saw the pink streak. no car for a week."],
			[0,"i can pick you up. leave the pink."],
			[1,"worth it tbh. did you get any college letters back yet?"],
			[0,"two yeses. ravencrest offered money and blackwood has a print studio open all night."],
			[1,"and jack"],
			[0,"and a very good print studio"],
			[1,"i'm scared we'll go away and forget how to talk to each other"],
			[0,"you called me yesterday to let me hear your cat snoring for nine minutes"],
			[1,"he was doing the whistle. you love the whistle."]
		],
		"choices":[["save me a recording for the dorm","making you a whole album. side b is purring"],["same time tomorrow?","he's free after dinner. i'll pencil you in"]]
	},
	{
		"handle":"jack_fm", "name":"Jack", "status":"campus radio  /  off air",
		"lines":[
			[1,"your song request got more calls than our entire show last week"],
			[0,"you said anything goes after eleven"],
			[1,"i stand by it. how's the new sketchbook?"],
			[0,"still blank. it's the nice one. i hate the first page."],
			[1,"spill coffee on it"],
			[0,"i just did. on purpose. i think i can make a bat out of the stain."],
			[1,"send it when you're done? we could use a logo for the night shift"],
			[0,"does the night shift pay"],
			[1,"one grilled cheese and the good seat by the window"]
		],
		"choices":[["cut it into triangles and i'm in","four triangles. i know the rules"],["throw in a radio dedication?","already had one picked out for you"]]
	},
	{
		"handle":"ink_stained", "name":"June", "status":"studio open until eleven",
		"lines":[
			[1,"Found your carving tools by the press. I put them in the blue drawer."],
			[0,"thanks ms park. can i use the press before class tomorrow?"],
			[1,"Of course. Another copy of the house?"],
			[0,"just one. dad tapes my prints up in the cab and the sun bleaches them."],
			[0,"he brings me the old ones. i keep them lined up on my floor."],
			[1,"I'd like to see those together. You could hang them in order, like film."],
			[0,"i never thought of that. you can tell which summers he drove out west."],
			[1,"Have you settled on a title?"]
		],
		"choices":[["how about 'miles from home'?","I like it. I'll save you the long wall."],["'leave one light on'","That's the one. See you bright and early."]]
	}
]
