"
I am a second host for examples, shaped as a client's Windows host would be.

A client is a package that extends the workbench; the client-shaped classes of the examples are written as such a package would write them, so they show the workbench's extension points at work.

With me the examples show that the workbench takes everything that depends on the system from its host. I am a {{gtClass:GtLHost}} whose services all differ from the macOS host's:
- a PowerShell-like shell ({{gtClass:GtLExampleOtherShell}}) and a terminal that runs it, not Terminal.app ({{gtClass:GtLExampleOtherTerminalApplication}}), so no script names /bin/;
- native paths with `C:` and backslashes ({{gtClass:GtLExampleOtherFiles}}), Windows download names ({{gtClass:GtLExampleOtherLayout}}), Claude trust keys of my own ({{gtClass:GtLExampleOtherConventions}}), a private folder name that does not depend on the user ({{gtClass:GtLExampleOtherAccount}}) and file names that are not case sensitive;
- fake processes with a process id of my own that count how often the workbench asks for it ({{gtClass:GtLExampleOtherProcesses}}, {{gtMethod:GtLExampleOtherHost>>#pidQuestions}}).

My VM path is macOS's, because the examples' fake installations are laid out as macOS's. A client gives its host to the workbench image through the workbench's environment, and to an agent image through {{gtMethod:GtLHost class>>#current:}}. Used by {{gtClass:GtLWorkbenchHostExamples}}, for instance {{gtMethod:GtLWorkbenchHostExamples>>#createAndLaunchOnAnotherHostWriteNoPosixScript}}.
"
Class {
	#name : 'GtLExampleOtherHost',
	#superclass : 'GtLHost',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'services' }
GtLExampleOtherHost >> agents [
	^ self service: #agents ifAbsent: [ GtLExampleOtherConventions new ]
]

{ #category : 'capabilities' }
GtLExampleOtherHost >> capabilities [
	^ GtLHost capabilityLabels keys asSet
]

{ #category : 'accessing' }
GtLExampleOtherHost >> defaultTerminalApplication [
	^ GtLExampleOtherTerminalApplication new
]

{ #category : 'testing' }
GtLExampleOtherHost >> isCaseSensitive [
	^ false
]

{ #category : 'services' }
GtLExampleOtherHost >> newAccount [
	^ GtLExampleOtherAccount new
]

{ #category : 'services' }
GtLExampleOtherHost >> newFiles [
	^ GtLExampleOtherFiles new
]

{ #category : 'services' }
GtLExampleOtherHost >> newLayout [
	^ GtLExampleOtherLayout new
]

{ #category : 'services' }
GtLExampleOtherHost >> newProcesses [
	^ GtLExampleOtherProcesses new
]

{ #category : 'services' }
GtLExampleOtherHost >> newShell [
	^ GtLExampleOtherShell new
]

{ #category : 'accessing' }
GtLExampleOtherHost >> pidQuestions [
	"How often the workbench asked me for the id of the current process."

	^ self processes pidQuestions
]

{ #category : 'accessing' }
GtLExampleOtherHost >> systemName [
	^ 'Other'
]
