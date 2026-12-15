"
I am an Iceberg repository for examples: a name, the location of its checkout and the packages Iceberg would say I hold. Code that finds a checkout by the package it holds, such as the requirements catalog and the Lepiter registration, takes a collection of me instead of IceRepository registry.
"
Class {
	#name : 'GtLFakeIcebergRepository',
	#superclass : 'Object',
	#instVars : [
		'name',
		'location',
		'packageNames'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'instance creation' }
GtLFakeIcebergRepository class >> named: aName location: aDirectory packageNames: theNames [
	^ self new
		setName: aName
		location: aDirectory
		packageNames: theNames
]

{ #category : 'testing' }
GtLFakeIcebergRepository >> includesPackageNamed: aName [
	^ packageNames includes: aName
]

{ #category : 'accessing' }
GtLFakeIcebergRepository >> location [
	^ location
]

{ #category : 'accessing' }
GtLFakeIcebergRepository >> name [
	^ name
]

{ #category : 'printing' }
GtLFakeIcebergRepository >> printOn: aStream [
	aStream
		nextPutAll: 'Fake Iceberg repository ';
		nextPutAll: name
]

{ #category : 'initialization' }
GtLFakeIcebergRepository >> setName: aName location: aDirectory packageNames: theNames [
	name := aName.
	location := aDirectory.
	packageNames := theNames
]
