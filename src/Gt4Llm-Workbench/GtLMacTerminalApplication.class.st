"
I am Terminal.app, the terminal a launch opens on macOS when its profile names none ({{gtMethod:GtLMacTerminalApplication class>>#isDefaultOn:}}); on Linux that is {{gtClass:GtLLinuxTerminalApplication}}.

I open a Terminal window through osascript that runs the wrapper script with /bin/sh, with the work session's title and, when it has an appearance, its colour as the background. The wrapper's path is quoted for sh, and the command and the title are AppleScript strings ({{gtMethod:GtLMacTerminalApplication>>#appleScriptStringOf:}}), so a quote or a backslash in them cannot break the launch. The first launch may make macOS ask for the Automation permission of Terminal; a launch that times out waiting for the agent's pid file reminds of it ({{gtMethod:GtLMacTerminalApplication>>#launchTimeoutHint}}).
"
Class {
	#name : 'GtLMacTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLMacTerminalApplication class >> isDefaultOn: aHost [
	"Terminal.app comes with macOS."

	^ aHost systemName = 'MacOS'
]

{ #category : 'persistence' }
GtLMacTerminalApplication class >> jsonType [
	^ 'macTerminal'
]

{ #category : 'opening' }
GtLMacTerminalApplication >> appleScriptStringOf: aString [
	^ '"'
		, ((aString copyReplaceAll: '\' with: '\\') copyReplaceAll: '"' with: '\"')
		, '"'
]

{ #category : 'launching' }
GtLMacTerminalApplication >> commandToOpen: aScriptFile titled: aTitle colored: anAppearance in: aWorkSession [
	^ (GtLCommand
		executable: '/usr/bin/osascript'
		arguments: (self
				scriptLinesFor: aScriptFile
				titled: aTitle
				colored: anAppearance))
		logFile: aWorkSession directory / 'logs' / 'terminal.log';
		yourself
]

{ #category : 'accessing' }
GtLMacTerminalApplication >> label [
	^ 'Terminal.app'
]

{ #category : 'launching' }
GtLMacTerminalApplication >> launchTimeoutHint [
	^ ' (did macOS ask for Automation permission for Terminal?)'
]

{ #category : 'opening' }
GtLMacTerminalApplication >> scriptLinesFor: aScriptFile titled: aTitle colored: anAppearance [
	| theLines |
	theLines := OrderedCollection new.
	theLines
		add: 'tell application "Terminal"';
		add: 'set t to do script '
				, (self appleScriptStringOf: 'exec /bin/sh ' , (GtLCommand shellQuoted: aScriptFile fullName));
		add: 'set custom title of t to ' , (self appleScriptStringOf: aTitle);
		add: 'set title displays custom title of t to true'.
	anAppearance
		ifNotNil: [ theLines
				add: 'set background color of t to {'
						, (', ' join: (anAppearance terminalRgb collect: #printString)) , '}' ].
	theLines
		add: 'activate';
		add: 'end tell'.
	^ (theLines
		flatCollect: [ :each | 
			{'-e'.
				each} ]) asArray
]
