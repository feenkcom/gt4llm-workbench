"
I am Terminal.app on macOS, the POSIX platform's default terminal there: I open a titled, colored window that runs a script in a folder.
"
Class {
	#name : 'GtLMacTerminalApplication',
	#superclass : 'GtLTerminalApplication',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'persistence' }
GtLMacTerminalApplication class >> jsonType [
	^ 'macTerminal'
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

{ #category : 'opening' }
GtLMacTerminalApplication >> scriptLinesFor: aScriptFile titled: aTitle colored: anAppearance [
	| theLines |
	theLines := OrderedCollection new.
	theLines
		add: 'tell application "Terminal"';
		add: 'set t to do script "exec /bin/sh ''' , aScriptFile fullName , '''"';
		add: 'set custom title of t to "' , (aTitle copyWithout: $") , '"';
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
