"
I am the terminal a launch opens on Linux when its profile names none ({{gtMethod:GtLLinuxTerminalApplication class>>#isDefaultOn:}}).

Linux has no terminal that every distribution installs, so I look for one when I open a window ({{gtMethod:GtLLinuxTerminalApplication>>#program}}): the program that the TERMINAL variable names, by its path or its name, else the first of {{gtMethod:GtLLinuxTerminalApplication class>>#knownPrograms}} that is installed, as my host finds programs ({{gtMethod:GtLHost>>#programNamed:usually:}}). xdg-terminal-exec and x-terminal-emulator (Debian and Ubuntu) come first, as they open the terminal chosen for the desktop; then kitty and ghostty, the terminals of GNOME (gnome-terminal, ptyxis, kgx), KDE (konsole) and Xfce (xfce4-terminal), and xterm. A TERMINAL with arguments is refused ({{gtMethod:GtLLinuxTerminalApplication>>#problemOfTerminal:}}): the arguments I pass depend on the program. xdg-terminal of xdg-utils is not one of them: on a desktop it does not know it runs the value of TERM as a program.

I run the wrapper script with /bin/sh. The arguments are those of the program I found ({{gtMethod:GtLLinuxTerminalApplication>>#argumentsFor:toRun:titled:colored:}}): kitty, ghostty and xterm take the work session's title and colour; x-terminal-emulator, gnome-terminal, kgx and xfce4-terminal only the title; ptyxis, konsole, xdg-terminal-exec and a program I do not know neither. The terminal's output goes to logs/terminal.log of the work session, which a launch that times out names ({{gtMethod:GtLLinuxTerminalApplication>>#launchTimeoutHint}}).

My host tells which programs are installed; my environment, from which I read TERMINAL, is the one of this image unless an example gives another.
"
Class {
	#name : 'GtLLinuxTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#instVars : [
		'host',
		'environment'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLLinuxTerminalApplication class >> forHost: aHost [
	^ self new
		host: aHost;
		yourself
]

{ #category : 'testing' }
GtLLinuxTerminalApplication class >> isDefaultOn: aHost [
	"I find the terminal that is installed when I open a window."

	^ aHost systemName = 'Linux'
]

{ #category : 'persistence' }
GtLLinuxTerminalApplication class >> jsonType [
	^ 'linuxTerminal'
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication class >> knownPrograms [
	"The programs I look for when TERMINAL names none, the preferred first: the terminal the desktop chose (xdg-terminal-exec, and Debian's and Ubuntu's x-terminal-emulator), those that take a title and a colour, the terminals of the GNOME, KDE and Xfce desktops, and xterm."

	^ #('xdg-terminal-exec' 'x-terminal-emulator' 'kitty' 'ghostty' 'gnome-terminal' 'ptyxis' 'kgx' 'konsole' 'xfce4-terminal' 'xterm')
]

{ #category : 'launching' }
GtLLinuxTerminalApplication >> argumentsFor: aProgramName toRun: aCommandLine titled: aTitle colored: anAppearance [
	"The arguments that make the terminal aProgramName open a window running aCommandLine (the program and its arguments), as each documents them. x-terminal-emulator takes what Debian's policy asks of every terminal it can name (-T and -e). A program I do not know gets -e, which most terminals take. xterm writes in black unless told otherwise, unreadable on the dark colours of a work session."

	| aBackground |
	aBackground := anAppearance ifNotNil: [ '#' , anAppearance terminalBackground ].
	aProgramName = 'xdg-terminal-exec' ifTrue: [ ^ aCommandLine ].
	aProgramName = 'kitty'
		ifTrue: [ ^ {'--title'.
				aTitle}
				, (aBackground
						ifNil: [ #() ]
						ifNotNil: [ {'-o'.
								'background=' , aBackground} ]) , aCommandLine ].
	aProgramName = 'ghostty'
		ifTrue: [ ^ {'--title=' , aTitle}
				, (aBackground ifNil: [ #() ] ifNotNil: [ {'--background=' , aBackground} ])
				, {'-e'} , aCommandLine ].
	(#('kgx' 'gnome-terminal') includes: aProgramName)
		ifTrue: [ ^ {'--title'.
				aTitle.
				'--'} , aCommandLine ].
	aProgramName = 'ptyxis'
		ifTrue: [ ^ {'--new-window'.
				'--'} , aCommandLine ].
	(#('x-terminal-emulator' 'xfce4-terminal') includes: aProgramName)
		ifTrue: [ ^ {'-T'.
				aTitle.
				aProgramName = 'xfce4-terminal' ifTrue: [ '-x' ] ifFalse: [ '-e' ]}
				, aCommandLine ].
	aProgramName = 'xterm'
		ifTrue: [ ^ {'-T'.
				aTitle}
				, (aBackground
						ifNil: [ #() ]
						ifNotNil: [ {'-bg'.
								aBackground.
								'-fg'.
								'white'} ]) , {'-e'} , aCommandLine ].
	^ {'-e'} , aCommandLine
]

{ #category : 'launching' }
GtLLinuxTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	| aProgram |
	aProgram := self program
			ifNil: [ ^ self
					error: 'no terminal found on Linux: install one of '
							, (', ' join: self class knownPrograms)
							, ', or name yours in the TERMINAL variable' ].
	^ (GtLCommand
		executable: aProgram
		arguments: (self
				argumentsFor: (aProgram copyAfterLast: $/)
				toRun: {'/bin/sh'.
						aScriptFile fullName}
				titled: aTitle
				colored: anAppearance))
		logFile: aWorkSession directory / 'logs' / 'terminal.log';
		yourself
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication >> environment [
	"The variables TERMINAL is read from; those of this image unless given."

	^ environment ifNil: [ Smalltalk os environment asDictionary ]
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication >> environment: aDictionary [
	environment := aDictionary
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication >> host [
	"The host that tells which programs are installed; the one of this VM when I am read from a record."

	^ host ifNil: [ GtLHost current ]
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication >> host: aHost [
	host := aHost
]

{ #category : 'accessing' }
GtLLinuxTerminalApplication >> label [
	^ 'Linux terminal'
]

{ #category : 'launching' }
GtLLinuxTerminalApplication >> launchTimeoutHint [
	"A terminal that cannot start, or xdg-terminal-exec without a terminal configured, says why only in its output."

	^ ' (the terminal''s output is in logs/terminal.log of the work session)'
]

{ #category : 'finding' }
GtLLinuxTerminalApplication >> pathOf: aProgramName [
	"The full path of the program aProgramName, itself a full path or a name the host finds (GtLHost>>#programNamed:usually:), or nil when it is not installed."

	aProgramName isEmpty ifTrue: [ ^ nil ].
	^ self host programNamed: aProgramName usually: nil
]

{ #category : 'finding' }
GtLLinuxTerminalApplication >> problemOfTerminal: aString [
	"Why TERMINAL cannot name the terminal, or nil: it names one program, by its path or its name, and the arguments I pass depend on that program."

	(aString anySatisfy: [ :each | each isSeparator ]) ifFalse: [ ^ nil ].
	^ 'TERMINAL is ''' , aString
		, ''', a program with arguments: name only the program, as its path or its name'
]

{ #category : 'finding' }
GtLLinuxTerminalApplication >> program [
	"The full path of the terminal program I open: the one TERMINAL names, else the first known one that is installed, or nil. A TERMINAL that names no installed program is passed over; one that holds arguments is refused (problemOfTerminal:)."

	| aTerminal |
	aTerminal := (self environment at: 'TERMINAL' ifAbsent: [ '' ]) trimBoth.
	(self problemOfTerminal: aTerminal)
		ifNotNil: [ :aProblem | ^ self error: aProblem ].
	{aTerminal} , self class knownPrograms
		do: [ :each | (self pathOf: each) ifNotNil: [ :aPath | ^ aPath ] ].
	^ nil
]

{ #category : 'testing' }
GtLLinuxTerminalApplication >> refusalToOpen [
	"No program is found: TERMINAL names none that is installed, and no known terminal is installed."

	^ self program
		ifNil: [ 'no terminal program is found on this Linux host: set TERMINAL or install one of '
				, (', ' join: self class knownPrograms) ]
		ifNotNil: [ nil ]
]
