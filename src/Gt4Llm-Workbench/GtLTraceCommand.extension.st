Extension { #name : 'GtLTraceCommand' }

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand >> endedWith: aProcessResult [
	exitCode := aProcessResult exitCode.
	outputTail := self tailOf: aProcessResult output , aProcessResult errorOutput
]

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand >> gtShellLineFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Command line';
		priority: 15;
		question: 'Which shell line runs this command again by hand, in its working directory, with the variables it set named but not given, so that the shell refuses it while one is not exported?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ self shellLine ];
		actionButtonIcon: BrGlamorousVectorIcons clipboard
			id: #'trace-command-copy'
			tooltip: 'Copy the command line'
			action: [ Clipboard clipboardText: self shellLine ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand class >> of: aCommand mode: aSymbol [
	^ self new setCommand: aCommand mode: aSymbol
]

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand >> setCommand: aCommand mode: aSymbol [
	commandLine := aCommand commandString.
	workingDirectory := aCommand workingDirectory
			ifNotNil: [ :aDirectory | aDirectory fullName ].
	variableNames := aCommand environment keys asSortedCollection asArray.
	removedVariableNames := aCommand removedVariables asSortedCollection asArray.
	mode := aSymbol
]

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand >> shellLine [
	"The command as a line to run by hand, in the dialect of the shell the process runner ran it through, whose quoting the recorded command line has (GtLCommand class>>#shell): in its working directory, without the variables it removed, and with those it set by name only, their values taken from the user's environment (values are never recorded)."

	^ self shellLineIn: GtLCommand shell
]

{ #category : '*Gt4Llm-Workbench' }
GtLTraceCommand >> shellLineIn: aShellDialect [
	^ aShellDialect
		handRunLineOf: commandLine
		in: workingDirectory
		removing: self removedVariableNames
		requiring: self variableNames
]
