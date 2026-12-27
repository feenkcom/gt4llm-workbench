Extension { #name : 'GtLTraceCommand' }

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
