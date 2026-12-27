"
I am the type of a path setting: any text, trimmed; an empty text means no path.

{{gtClass:GtLHomePathSettingType}} is the stricter type of a folder an agent uses wherever it runs.
"
Class {
	#name : 'GtLPathSettingType',
	#superclass : 'GtLTextSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLPathSettingType >> name [
	^ 'path'
]
