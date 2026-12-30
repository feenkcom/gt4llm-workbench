"
I am the terminal a launch opens on Linux when its profile names none ({{gtMethod:GtLLinuxTerminalApplication class>>#isDefaultOn:}}).

Linux has no terminal that every distribution installs, so I look for one when I open a window ({{gtMethod:GtLLinuxTerminalApplication>>#program}}): the program that the TERMINAL variable names, else the first of {{gtMethod:GtLLinuxTerminalApplication class>>#knownPrograms}} that is in a folder of PATH. xdg-terminal-exec comes first of these, as it opens the terminal the user chose for the desktop. xdg-terminal of xdg-utils is not one of them: on a desktop it does not know it runs the value of TERM as a program.

I run the wrapper script with /bin/sh. The arguments are those of the program I found ({{gtMethod:GtLLinuxTerminalApplication>>#argumentsFor:toRun:titled:colored:}}): kitty, ghostty and xterm take the work session's title and colour, kgx and gnome-terminal only the title, and xdg-terminal-exec and a program I do not know neither.

My host tells which programs are installed; my environment is the one of this image unless an example gives another.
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
	"The programs I look for in PATH when TERMINAL names none, the preferred first."

	^ #('xdg-terminal-exec' 'kitty' 'ghostty' 'kgx' 'xterm')
]

{ #category : 'launching' }
GtLLinuxTerminalApplication >> argumentsFor: aProgramName toRun: aCommandLine titled: aTitle colored: anAppearance [
	"The arguments that make the terminal aProgramName open a window running aCommandLine (the program and its arguments). A program I do not know gets -e, which most terminals take. xterm writes in black unless told otherwise, unreadable on the dark colours of a work session."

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
	"The variables TERMINAL and PATH are read from; those of this image unless given."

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

{ #category : 'finding' }
GtLLinuxTerminalApplication >> pathOf: aProgramName [
	"The full path of the program aProgramName, itself a full path or a name in a folder of PATH, or nil when it is not installed."

	aProgramName isEmpty ifTrue: [ ^ nil ].
	(aProgramName beginsWith: '/')
		ifTrue: [ ^ (self host hasProgram: aProgramName)
				ifTrue: [ aProgramName ]
				ifFalse: [ nil ] ].
	^ (((self environment at: 'PATH' ifAbsent: [ '' ]) substrings: ':')
		select: [ :each | each beginsWith: '/' ]
		thenCollect: [ :each | each , '/' , aProgramName ])
		detect: [ :each | self host hasProgram: each ]
		ifNone: [ nil ]
]

{ #category : 'finding' }
GtLLinuxTerminalApplication >> program [
	"The full path of the terminal program I open: the one TERMINAL names, else the first known one that is installed, or nil. A TERMINAL that names no installed program is passed over."

	{self environment at: 'TERMINAL' ifAbsent: [ '' ]} , self class knownPrograms
		do: [ :each | (self pathOf: each) ifNotNil: [ :aPath | ^ aPath ] ].
	^ nil
]
