"
I am the setting of the MCP port range of the work sessions, which refuses a range that leaves no port for them.

The workbench tools are served on the last port of this range unless the setting workbenchToolsPort names another ({{gtMethod:GtLWorkbenchSettings>>#workbenchToolsPortOrDefault}}), and no work session is given that port; so a range of one port that is the workbench tools' port is refused, with the remedy: two ports at least, or the workbench tools' port outside the range.
"
Class {
	#name : 'GtLMcpPortRangeSetting',
	#superclass : 'GtLWorkbenchSetting',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private' }
GtLMcpPortRangeSetting >> valueFrom: aString in: aSettings [
	"The work sessions take the ports of the range other than the workbench tools' port."

	| aRange aToolsPort |
	aRange := self valueFrom: aString.
	aToolsPort := aSettings workbenchToolsPort ifNil: [ aRange last ].
	(aRange first = aRange last and: [ aRange first = aToolsPort ])
		ifTrue: [ self
				error: (type textOf: aRange)
						, ' leaves no port for the work sessions: its only port is the workbench tools'' port; give the range two ports at least, or set the workbench tools'' port outside it' ].
	^ aRange
]
