"
I am the file logger of a {{gtClass:GtLBeaconLogFile}}: GT's file logger with a filter and a flush after each line.

I write only the signals my filter accepts, those of the log's origins, so that the observers of several consumers in one image (a real one and those of examples) never write into each other's files. I flush each line, so that an image that is killed loses none.
"
Class {
	#name : 'GtLBeaconFileLogger',
	#superclass : 'FileLogger',
	#instVars : [
		'filter'
	],
	#category : 'Gt4Llm-Operations-Beacon-Log',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Log'
}

{ #category : 'accessing' }
GtLBeaconFileLogger >> filter: aBlock [
	filter := aBlock
]

{ #category : 'logging' }
GtLBeaconFileLogger >> nextPut: aSignal [
	(filter isNil or: [ filter value: aSignal ]) ifFalse: [ ^ self ].
	super nextPut: aSignal.
	self flushLog
]
