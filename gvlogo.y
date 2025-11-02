%{
// Finished Modified Code: Hayden Oly
#define WIDTH 640
#define HEIGHT 480

#include <math.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <SDL2/SDL.h>

static SDL_Window* window;
static SDL_Renderer* rend;
static SDL_Texture* texture;
static SDL_Thread* background_id;
static SDL_Event event;
static int running = 1;
static const int PEN_EVENT = SDL_USEREVENT + 1;
static const int DRAW_EVENT = SDL_USEREVENT + 2;
static const int COLOR_EVENT = SDL_USEREVENT + 3;

typedef struct color_t {
	unsigned char r;
	unsigned char g;
	unsigned char b;
} color;

static color current_color;
static double x = WIDTH / 2;
static double y = HEIGHT / 2;
static int pen_state = 1;
static double direction = 0.0;

int yylex(void);
int yyerror(const char* s);
void startup();
int run(void* data);
void prompt();
void penup();
void pendown();
void move(int num);
void turn(int dir);
void output(const char* s);
void get_color();
void change_color(int r, int g, int b);
void clear();
void save(const char* path);
void shutdown();
void goto_xy(float x1, float y1); //goto function that was required
void where(); //where function that was required
float variables[128]; // Symbol table for added variables

%}

%union {
	int   i;
	double f;
	char* s;
	char c;
}

%locations

%token SEP
%token PENUP PENDOWN PRINT COLOR CLEAR TURN MOVE SAVE GOTO WHERE
%token CHANGE_COLOR
%token LOOP
%token END
%token EQUALS PLUS SUB MULT DIV 
%token <c> VARIABLE
%token <f> NUMBER 
%token <s> STRING QSTRING IDENT


%type <f> expression 

%%

program:		statement_list				{ printf("Program complete."); shutdown(); exit(0); }
		;
statement_list:		statement					
		|	statement statement_list
		;
statement:		command SEP					{ prompt(); }
		|	error SEP 					{ yyerrok; prompt(); }
		;
command:		PENUP						{ penup(); }
		|		PENDOWN						{ pendown(); }
		|		PRINT QSTRING			{ printf("%s", $2); } // quoted string
		|		SAVE STRING				{ save($2); } //save image
		|		CHANGE_COLOR NUMBER NUMBER NUMBER	{ change_color($2, $3, $4); } //change to specific R G B input
		|		COLOR					{ get_color(); } //print color
		|		CLEAR					{ clear(); } //clear the screen
		|		TURN NUMBER				{ turn($2); } //turn the "turtle" certain amount
		|		MOVE NUMBER				{ move($2); } // move the "turtle" in a certain direction
		|		GOTO NUMBER NUMBER					{ goto_xy($2, $3); } // move the "turtle to a specified point"
		|		WHERE					{ where(); } //print current pos
		|		VARIABLE EQUALS NUMBER	{ variables[$1] = $3; } // var to num
		|		expression				{ printf("Expression\n"); }
		|       END 					{ printf("Program Done.\n"); shutdown(); exit(0); } // Added this my self to make the exit more clean and less buggy because sometimes i'd get stuck in the system and had task manager to close it
		;	
				
expression:	
		    NUMBER 									 { $$ = $1; }
		|	VARIABLE							{ $$ = variables[(int)$1]; }	
		|   NUMBER PLUS expression				{ $$ = $1 + $3; }
		|	NUMBER MULT expression				{ $$ = $1 * $3; }
		|	NUMBER SUB expression				{ $$ = $1 - $3; }
		|	NUMBER DIV expression				{ $$ = $1 / $3; }
		;

%%

int main(int argc, char** argv){
	startup();
	return 0;
}

int yyerror(const char* s){
	printf("Error: %s\n", s);
	return -1;
};

void prompt(){
	printf("gv_logo > ");
}

// Required function moves the "turtle" to a specific cord
void goto_xy(float x1, float y1){
	x = x1;
	y = y1;
}

// prints out the color information
void get_color(){
	printf("R: %d, G: %d, B: %d\n", current_color.r, current_color.g, current_color.b);
}

// prints the x and y coords
void where(){
	printf("%f, %f\n", x, y);
}

void penup(){
	event.type = PEN_EVENT;		
	event.user.code = 0;
	SDL_PushEvent(&event);
}

void pendown() {
	event.type = PEN_EVENT;		
	event.user.code = 1;
	SDL_PushEvent(&event);
}

void move(int num){
	event.type = DRAW_EVENT;
	event.user.code = 1;
	event.user.data1 = (void*)(intptr_t)num; // Used (void*)(intptr_t) to avoid the warning "pointer from integer of different size"
											 // this works because intptr_t guarantees the value is converted using a type the same size as a pointer
											 // I used this for the turn void function too 
	SDL_PushEvent(&event);
}

void turn(int dir){
	event.type = PEN_EVENT;
	event.user.code = 2;
	event.user.data1 = (void*)(intptr_t)dir;
	SDL_PushEvent(&event);
}

void output(const char* s){
	printf("%s\n", s);
}

void change_color(int r, int g, int b){
	event.type = COLOR_EVENT;
	current_color.r = r;
	current_color.g = g;
	current_color.b = b;
	SDL_PushEvent(&event);
}

void clear(){
	event.type = DRAW_EVENT;
	event.user.code = 2;
	SDL_PushEvent(&event);
}

void startup(){
	SDL_Init(SDL_INIT_VIDEO);
	window = SDL_CreateWindow("GV-Logo", SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, WIDTH, HEIGHT, SDL_WINDOW_SHOWN);
	if (window == NULL){
		yyerror("Can't create SDL window.\n");
	}
	
	//rend = SDL_CreateRenderer(window, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_TARGETTEXTURE);
	rend = SDL_CreateRenderer(window, -1, SDL_RENDERER_SOFTWARE | SDL_RENDERER_TARGETTEXTURE);
	SDL_SetRenderDrawBlendMode(rend, SDL_BLENDMODE_BLEND);
	SDL_SetRenderDrawColor(rend, 255, 255, 255, 255);
	texture = SDL_CreateTexture(rend, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, WIDTH, HEIGHT);
	if(texture == NULL){
		printf("Texture NULL.\n");
		exit(1);
	}
	SDL_SetRenderTarget(rend, texture);
	SDL_RenderSetScale(rend, 3.0, 3.0);

	background_id = SDL_CreateThread(run, "Parser thread", (void*)NULL);
	if(background_id == NULL){
		yyerror("Can't create thread.");
	}
	while(running){
		SDL_Event e;
		while( SDL_PollEvent(&e) ){
			if(e.type == SDL_QUIT){
				running = 0;
			}
			if(e.type == PEN_EVENT){
				if(e.user.code == 2){
					double degrees = ((int)(intptr_t)e.user.data1) * M_PI / 180.0;
					direction += degrees;
				}
				pen_state = e.user.code;
			}
			if(e.type == DRAW_EVENT){
				if(e.user.code == 1){
					int num = (int)(intptr_t)event.user.data1;
					double x2 = x + num * cos(direction);
					double y2 = y + num * sin(direction);
					if(pen_state != 0){
						SDL_SetRenderTarget(rend, texture);
						SDL_RenderDrawLine(rend, x, y, x2, y2);
						SDL_SetRenderTarget(rend, NULL);
						SDL_RenderCopy(rend, texture, NULL, NULL);
					}
					x = x2;
					y = y2;
				} else if(e.user.code == 2){
					SDL_SetRenderTarget(rend, texture);
					SDL_RenderClear(rend);
					SDL_SetTextureColorMod(texture, current_color.r, current_color.g, current_color.b);
					SDL_SetRenderTarget(rend, NULL);
					SDL_RenderClear(rend);
				}
			}
			if(e.type == COLOR_EVENT){
				SDL_SetRenderTarget(rend, NULL);
				SDL_SetRenderDrawColor(rend, current_color.r, current_color.g, current_color.b, 255);
			}
			if(e.type == SDL_KEYDOWN){
			}

		}
		//SDL_RenderClear(rend);
		SDL_RenderPresent(rend);
		SDL_Delay(1000 / 60);
	}
}

int run(void* data){
	prompt();
	yyparse();
}

void shutdown(){
	running = 0;
	SDL_WaitThread(background_id, NULL);
	SDL_DestroyWindow(window);
	SDL_Quit();
}

void save(const char* path){
	SDL_Surface *surface = SDL_CreateRGBSurface(0, WIDTH, HEIGHT, 32, 0, 0, 0, 0);
	SDL_RenderReadPixels(rend, NULL, SDL_PIXELFORMAT_ARGB8888, surface->pixels, surface->pitch);
	SDL_SaveBMP(surface, path);
	SDL_FreeSurface(surface);
}
