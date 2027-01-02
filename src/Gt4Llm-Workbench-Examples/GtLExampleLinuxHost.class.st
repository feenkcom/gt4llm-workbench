"
I am a fake Linux host for examples whose default terminal ({{gtClass:GtLLinuxTerminalApplication}}) reads TERMINAL from no variable, not from this image's environment, so which terminal program I find depends only on the programs I have ({{gtMethod:GtLFakeHost>>#withoutProgram:}}). Used by {{gtMethod:GtLWorkbenchRunModeExamples>>#theGuardRefusesATerminalTheHostNoLongerFinds}}.
"
Class {
	#name : 'GtLExampleLinuxHost',
	#superclass : 'GtLFakeHost',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleLinuxHost class >> withoutTerminalsProcesses: aProcessService [
	"A Linux host whose PATH is /usr/bin, which has none of the known terminal programs."

	| aHost |
	aHost := self on: GtLHost linux processes: aProcessService.
	aHost imagePath: '/usr/bin'.
	GtLLinuxTerminalApplication knownPrograms
		do: [ :each | aHost withoutProgram: '/usr/bin/' , each ].
	^ aHost
]

{ #category : 'accessing' }
GtLExampleLinuxHost >> defaultTerminalApplication [
	^ (GtLLinuxTerminalApplication forHost: self)
		environment: Dictionary new;
		yourself
]
