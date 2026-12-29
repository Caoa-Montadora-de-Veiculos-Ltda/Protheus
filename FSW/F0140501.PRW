#INCLUDE "totvs.ch"

/*/{Protheus.doc} F0140501
Grava Inclusao/Alteracao/Exclusao de campos na Trilha (SZH)
@type function
@author Renato B
@since 27/11/2025
/*/
User Function F0140501()

	Local aArea
	Local oModel
	Local cNumCnt
	Local nOpc

	Private lRevisao    := .F.
	Private cRevisObj

	If !FwIsInCallStack('CN300APROV') .and. ;	// Aprovação da Revisão
		!FwIsInCallStack('A097PROCLIB')	// Aprovação do Contrato originado no MATA094

		aArea     := GetArea()
		oModel    := PARAMIXB[1]
		cNumCnt   := oModel:GetValue("CN9MASTER","CN9_NUMERO")
		cRevisObj := oModel:GetValue("CN9MASTER","CN9_REVISA")
		nOpc      := oModel:GetOperation()
		lRevisao  := FwIsInCallStack("Cn300Rev") //FWIsInCallStack('CN300RAdit')

		If lRevisao .Or. nOpc == 4   //Alteracao ou Aditivo
			Processa({|| fGrvAlt(oModel, lRevisao)}, "Gerando historico de segurança, aguarde...")
		ElseIf nOpc == 3 .Or. nOpc == 5
			Processa({|| fGrvInc(cNumCnt,nOpc,"CT")}, "Gerando historico de segurança, aguarde...")
		EndIF
		RestArea(aArea)
	Endif

Return Nil

/*/{Protheus.doc} fGrvInc
Grava a inclusao dos campos
@type function
@author Gilvan
@since 10/10/2025
/*/
/*/{Protheus.doc} fGrvInc

Grava a inclusao dos campos

@type function 
@author Gilvan
@since 10/10/2025 
/*/
Static Function fGrvInc(cNumCnt,nOpc,cTipo)

	Local _cMotivo      := IIF(nOpc == 3, "INCLUSAO DO CONTRATO","EXCLUSÃO DO CONTRATO")
	Local _cOper        := IIF(nOpc == 3, "I","E")
	Local _cUsuario     := RETCODUSR()

	RecLock( "SZH", .T.)
	SZH->ZH_FILIAL  :=  XFilial("SZH")
	SZH->ZH_ORIGEM  :=  cTipo
	SZH->ZH_DOCTO   :=  Substr(cNumCnt,7,9)
	SZH->ZH_ITEM    :=  ""
	SZH->ZH_REVISAO :=  cRevisObj   //_cRevisao
	SZH->ZH_OPER    :=  _cOper
	SZH->ZH_CAMPO   :=  ""
	SZH->ZH_INFOANT :=  ""
	SZH->ZH_INFATUA :=  ""
	SZH->ZH_TITULO  :=  ""
	SZH->ZH_MOTIVO  :=  _cMotivo
	SZH->ZH_NUMREG  :=  0
	SZH->ZH_CODUSU  :=  _cUsuario
	SZH->ZH_DATAI   :=  Date()
	SZH->ZH_HORAI   :=  Time()
	SZH->(MsUnlocK())

Return Nil

/*/{Protheus.doc} fGrvAlt
Grava a alteração dos campos
@type function
@author Gilvan
@since 10/10/2025
/*/

Static Function fGrvAlt(oModel, lRevisao)

	Local aCampos   := {}
	Local _aMens    := {}
	Local _cVar1    := ""
	Local _cVar2    := ""
	Local _cAlias   := ""
	Local cCampoatu := ""
	Local _cMens    := ""
	Local _ItemGrd  := ""
	Local nGrid     := 0
	Local x
	Local cMotivo   := ""
	Local oModelcna := oModel:GetModel('CNADETAIL')
	Local oModelcnb := oModel:GetModel('CNBDETAIL')
	Local oModelcnc := oModel:GetModel('CNCDETAIL')
	Local oModelcnh := oModel:GetModel('CNHDETAIL')
	Local oModelcxo := oModel:GetModel('CXODETAIL')
	Local oModelcxp := oModel:GetModel('CXPDETAIL')
	Local oModelcnz := oModel:GetModel('CNZDETAIL')

	Local cNumFil   := IIf(lRevisao, XFilial("CN9"), oModel:GetValue("CN9MASTER", "CN9_FILIAL")) 
	Local cNumCt    := oModel:GetValue("CN9MASTER", "CN9_NUMERO")
	Local cRevisa   := oModel:GetValue("CN9MASTER", "CN9_REVISA")
	Local cCN9Num
	Local cCposFora := SuperGetMV("MV_F01405A",, "CN9_CODJUS/CNB_SLDFRT")
	Local cCposForaO:= "CNB_FRETE/CNB_DESPES/CNB_SEGURO"

	If lRevisao
		cRevisa     := RetUltRevi(cNumCt, cRevisa)
		//Quando alteração de revisão não obtém texto da justificativa
		If !(FwIsInCallStack("CN300Alter"))
			cMotivo     := oModel:GetValue("CN9MASTER", "CN9_JUSTIF")
		EndIf
	Endif

	//INICIO - Verifica alterações no cabeçalho - Tabela CN9

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CN9"

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(1))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CN9->(CN9_FILIAL+CN9_NUMERO+CN9_REVISA) == cNumFil + cNumct + cRevisa

			For x := 1 To Len(aCampos)

				cCampoatu := aCampos[x][1]

				IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModel:GetValue("CN9MASTER",cCampoatu)) <> "U"

					IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModel:GetValue("CN9MASTER",cCampoatu)

						If ValType(oModel:GetValue("CN9MASTER",cCampoatu)) == "N"

							//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
							//_cVar2 := cValToChar(oModel:GetValue("CN9MASTER",cCampoatu))

							_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
							_cVar2 := AllTrim(Transform(oModel:GetValue("CN9MASTER",cCampoatu),X3PICTURE(cCampoatu)))

						ElseIf ValType(oModel:GetValue("CN9MASTER",cCampoatu)) == "D"

							_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
							_cVar2 := DtoC(oModel:GetValue("CN9MASTER",cCampoatu))

						ElseIf ValType(oModel:GetValue("CN9MASTER",cCampoatu)) == "L"

							_cVar1 := "Falso"
							_cVar2 := "Verdadeiro"

						ElseIf ValType(oModel:GetValue("CN9MASTER",cCampoatu)) == "L"

							_cVar1 := "Verdadeiro"
							_cVar2 := "Falso"

						Else
							_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
							_cVar2 := AllTrim(oModel:GetValue("CN9MASTER",cCampoatu))
						Endif

						_NumReg := (_cAlias)->(RecNo())
						_cMens  := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2 +" "

						AAdd( _aMens,{   _cMens,;
							""                  ,;  //numero do item
						_NumReg            , ;  //Registro do item
						"A"                , ;  //Tipo de Operação
						cCampoatu          , ;  //Campo
						_cVar1             , ;  //Conteudo anterior
						_cVar2             , ;  //Conteudo Alterado
						RetTitle(cCampoatu)  ;  //Conteudo Titulo
						})
					Endif

				Endif

			Next

			(_cAlias)->(DBSkip())

		EndDo

	Endif

	SX3->(DbCloseArea())

	// FIM - Verifica alterações no cabeçalho - Tabela CN9

	//INICIO - Verifica alterações no GRID PLANILHA - Tabela CNA

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CNA"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(1))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CNA->(CNA_FILIAL+CNA_CONTRA+CNA_REVISA) == cNumFil + cNumct + cRevisa

			//Percorrendo a grid
			For nGrid := 1 To oModelcna:Length()

				x := 0

				oModelcna:GoLine(nGrid)

				If oModelcna:IsDeleted()

					_NumReg := (_cAlias)->(RecNo())
					_cMens  := "Exclusão de uma planilha: "+AllTrim(oModelcna:GetValue("CNA_NUMERO"))

					AAdd( _aMens,{  _cMens  ,;
						""      ,;  //numero do item
					_NumReg ,;  //Registro do item
					"E"     ,;  //Tipo de Operação
					""      ,;  //Campo
					""      ,;  //Conteudo anterior
					_cMens  ,;  //Conteudo Alterado
					""       ;  //Conteudo Titulo
					})

					(_cAlias)->(DBSkip())

				else

					If !oModelcna:IsInserted()

						For x := 1 To Len(aCampos)

							cCampoatu := aCampos[x][1]

							IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcna:GetValue(cCampoatu)) <> "U"

								IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcna:GetValue(cCampoatu)

									If ValType(oModelcna:GetValue(cCampoatu)) == "N"

										//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) 
										//_cVar2 := cValToChar(oModelcna:GetValue(cCampoatu))

										_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
										_cVar2 := AllTrim(Transform(oModelcna:GetValue(cCampoatu),X3PICTURE(cCampoatu)))
										

									ElseIf ValType(oModelcna:GetValue(cCampoatu)) == "D"

										_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := DtoC(oModelcna:GetValue(cCampoatu))

									ElseIf ValType(oModelcna:GetValue(cCampoatu)) == "L"

										_cVar1 := "Falso"
										_cVar2 := "Verdadeiro"

									ElseIf ValType(oModelcna:GetValue(cCampoatu)) == "L"

										_cVar1 := "Verdadeiro"
										_cVar2 := "Falso"

									Else
										_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := AllTrim(oModelcna:GetValue(cCampoatu))
									Endif

									_NumReg  := (_cAlias)->(RecNo())
									_cMens   := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

									AAdd( _aMens,{   _cMens,;
										""                  ,;  //numero do item
									_NumReg            , ;  //Registro do item
									"A"                , ;  //Tipo de Operação
									cCampoatu          , ;  //Campo
									_cVar1             , ;  //Conteudo anterior
									_cVar2             , ;  //Conteudo Alterado
									RetTitle(cCampoatu)  ;  //Conteudo Titulo
									})
								Endif
							Endif
						Next

						(_cAlias)->(DBSkip())
					Else

						_cMens  := "Inclusão de uma nova planilha: "+AllTrim(oModelcna:GetValue("CNA_NUMERO"))

						AAdd( _aMens,{  _cMens                          ,;
							""                              ,;  //numero do item
						0                               ,;  //Registro do item
						"A"                             ,;  //Tipo de Operação
						""                              ,;  //Campo
						""                              ,;  //Conteudo anterior
						_cMens                          ,;  //Conteudo Alterado
						""                               ;  //Conteudo Titulo
						})
					Endif
				Endif
			Next
		EndDo
	Endif

	SX3->(DbCloseArea())

	// FIM - Verifica alterações no GRID PLANILHA - Tabela CNA

	//INICIO - Verifica alterações no GRID ITENS PLANILHA - Tabela CNB

	If (nQtdGrid := oModelcnb:Length()) > 0

		SX3->(DbSetOrder(1))
		DbSelectArea("SX3")

		_cAlias := "CNB"

		aCampos := {}
		nGrid   := 0

		IF SX3->( dbSeek( (_cAlias) ) )

			While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

				If CpoUsado(X3_CAMPO) .AND. (ALLTRIM(X3_CAMPO) $ cCposForaO .Or. ! ALLTRIM(X3_CAMPO) $ cCposFora)

					AADD(aCampos,{SX3->X3_CAMPO})

				Endif

				SX3->(DBSkip())

			Enddo
		Endif

		oModelcnb:GoLine( 1)
		cCN9Num := oModelcnb:GetValue("CNB_NUMERO")

		(_cAlias)->(DbSetOrder(1)) //CNB_FILIAL+CNB_CONTRA+CNB_REVISA+CNB_NUMERO+CNB_ITEM
		DbSelectArea(_cAlias)
		IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa + cCN9Num + "001")    // Primeiro item/produto
			While !(_cAlias)->( Eof() ) .AND. CNB->(CNB_FILIAL+CNB_CONTRA+CNB_REVISA) == cNumFil + cNumct + cRevisa

				//Percorrendo a grid
				For nGrid := 1 To oModelcnb:Length()

					x := 0

					//Posicionando na linha atual do grid
					oModelcnb:GoLine(nGrid)

					If oModelcnb:IsDeleted()

						_NumReg := (_cAlias)->(RecNo())
						_cMens  := "Exclusão de um item/produto da planilha: "+AllTrim(oModelcnb:GetValue("CNB_PRODUT"))

						AAdd( _aMens,{  _cMens  ,;
							""      ,;  //numero do item
						_NumReg ,;  //Registro do item
						"E"     ,;  //Tipo de Operação
						""      ,;  //Campo
						""      ,;  //Conteudo anterior
						_cMens  ,;  //Conteudo Alterado
						""   ;  //Conteudo Titulo
						})

						(_cAlias)->(DBSkip())

					else

						If !oModelcnb:IsInserted()

							For x := 1 To Len(aCampos)

								cCampoatu  := aCampos[x][1]

								If Alltrim(cCampoatu)=="CNB_FRETE"
									cCampoatuO := "CNB_SLDFRT"
								ElseIf Alltrim(cCampoatu)=="CNB_DESPES"
									cCampoatuO := "CNB_SLDDSP"
								ElseIf Alltrim(cCampoatu)=="CNB_SEGURO"
									cCampoatuO := "CNB_SLDSEG"
								Else
									cCampoatuO := aCampos[x][1]
								End

								IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatuO)))) <> "U" .AND. ValType(oModelcnb:GetValue(cCampoatu)) <> "U"

									IF (_cAlias)->(FieldGet(FieldPos(cCampoatuO))) <> oModelcnb:GetValue(cCampoatu)

										If ValType(oModelcnb:GetValue(cCampoatu)) == "N"
											
											_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatuO))),X3PICTURE(cCampoatuO)))
											_cvar2 := AllTrim(Transform((oModelcnb:GetValue(cCampoatu)),X3PICTURE(cCampoatuO)))

										ElseIf ValType(oModelcnb:GetValue(cCampoatu)) == "D"

											_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
											_cVar2 := DtoC(oModelcnb:GetValue(cCampoatu))

										ElseIf ValType(oModelcnb:GetValue(cCampoatu)) == "L"

											_cVar1 := "Falso"
											_cVar2 := "Verdadeiro"

										ElseIf ValType(cCampoatu) == "L"

											_cVar1 := "Verdadeiro"
											_cVar2 := "Falso"

										Else
											_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
											_cVar2 := AllTrim(oModelcnb:GetValue(cCampoatu))
										Endif

										_ItemGrd := AllTrim(oModelcnb:GetValue("CNB_ITEM"))
										_NumReg  := (_cAlias)->(RecNo())
										_cMens   := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

										AAdd( _aMens,{  _cMens,;
											_ItemGrd           , ;  //numero do item
										_NumReg            , ;  //Registro do item
										"A"                , ;  //Tipo de Operação
										cCampoatu          , ;  //Campo
										_cVar1             , ;  //Conteudo anterior
										_cVar2             , ;  //Conteudo Alterado
										RetTitle(cCampoatu)  ;  //Conteudo Titulo
										})
									Endif
								Endif
							Next

							(_cAlias)->(DBSkip())
						ElseIf oModelcnb:IsInserted()

							_ItemGrd := AllTrim(oModelcnb:GetValue("CNB_ITEM"))
							_cMens  := "Inclusão de um novo produto: "+AllTrim(oModelcnb:GetValue("CNB_PRODUT"))

							AAdd( _aMens,{  _cMens     ,;
								_ItemGrd           , ;  //numero do item
							0          ,;  //Registro do item
							"A"        ,;  //Tipo de Operação
							""         ,;  //Campo
							""         ,;  //Conteudo anterior
							_cMens     ,;  //Conteudo Alterado
							""          ;  //Conteudo Titulo
							})
						Endif
					Endif
				Next
			EndDo
		Endif
		// FIM - Verifica alterações no GRID ITEM PLANILHAS - Tabela CNB
	Endif

	//INICIO - Verifica alterações no GRID FORNECEDORES - Tabela CNC

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CNC"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(1))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CNC->(CNC_FILIAL+CNC_NUMERO+CNC_REVISA) == cNumFil + cNumct + cRevisa

			//Percorrendo a grid
			For nGrid := 1 To oModelcnc:Length()

				x := 0

				//Posicionando na linha atual do grid
				oModelcnc:GoLine(nGrid)

				If oModelcnc:IsDeleted()

					_NumReg := (_cAlias)->(RecNo())
					_cMens  := "Exclusão de um fornecedor: "+AllTrim(oModelcnc:GetValue("CNC_CODIGO"))

					AAdd( _aMens,{  _cMens  ,;
						""      ,;  //numero do item
					_NumReg ,;  //Registro do item
					"E"     ,;  //Tipo de Operação
					""      ,;  //Campo
					""      ,;  //Conteudo anterior
					_cMens  ,;  //Conteudo Alterado
					""       ;  //Conteudo Titulo
					})

					(_cAlias)->(DBSkip())

				else

					If !oModelcnc:IsInserted()

						For x := 1 To Len(aCampos)

							cCampoatu := aCampos[x][1]

							IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcnc:GetValue(cCampoatu)) <> "U"

								IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcnc:GetValue(cCampoatu)

									If ValType(oModelcnc:GetValue(cCampoatu)) == "N"

										//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										//_cVar2 := cValToChar(oModelcnc:GetValue(cCampoatu))

										_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
										_cvar2 := AllTrim(Transform((oModelcnc:GetValue(cCampoatu)),X3PICTURE(cCampoatu)))

									ElseIf ValType(oModelcnc:GetValue(cCampoatu)) == "D"

										_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := DtoC(oModelcnc:GetValue(cCampoatu))

									ElseIf ValType(oModelcnc:GetValue(cCampoatu)) == "L"

										_cVar1 := "Falso"
										_cVar2 := "Verdadeiro"

									ElseIf ValType(cCampoatu) == "L"

										_cVar1 := "Verdadeiro"
										_cVar2 := "Falso"

									Else
										_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := AllTrim(oModelcnc:GetValue(cCampoatu))
									Endif

									_NumReg := (_cAlias)->(RecNo())
									_cMens  := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

									AAdd( _aMens,{  _cMens,;
										""                  ,;  //numero do item
									_NumReg            , ;  //Registro do item
									"A"                , ;  //Tipo de Operação
									cCampoatu          , ;  //Campo
									_cVar1             , ;  //Conteudo anterior
									_cVar2             , ;  //Conteudo Alterado
									RetTitle(cCampoatu)  ;  //Conteudo Titulo
									})
								Endif
							Endif
						Next

						(_cAlias)->(DBSkip())
					Else

						_cMens  := "Inclusão de um novo fornecedor: "+AllTrim(oModelcnc:GetValue("CNC_CODIGO"))

						AAdd( _aMens,{  _cMens     ,;
							""         ,;  //numero do item
						0          ,;  //Registro do item
						"A"        ,;  //Tipo de Operação
						""         ,;  //Campo
						""         ,;  //Conteudo anterior
						_cMens     ,;  //Conteudo Alterado
						""          ;  //Conteudo Titulo
						})
					Endif
				Endif
			Next
		EndDo
	Endif

	// FIM - Verifica alterações no GRID FORNECEDORES - Tabela CNC

	//INICIO - Verifica alterações no GRID MULTAS/BONIFICACOES - Tabela CNH

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CNH"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(3))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CNH->(CNH_FILIAL+CNH_NUMERO+CNH_REVISA) == cNumFil + cNumct + cRevisa

			//Percorrendo a grid
			For nGrid := 1 To oModelcnh:Length()

				x := 0

				//Posicionando na linha atual do grid
				oModelcnh:GoLine(nGrid)

				If oModelcnh:IsDeleted()

					_NumReg := (_cAlias)->(RecNo())
					_cMens  := "Exclusão de uma multa/bonificação: "+AllTrim(oModelcnh:GetValue("CNH_CODIGO"))

					AAdd( _aMens,{  _cMens  ,;
						""      ,;  //numero do item
					_NumReg ,;  //Registro do item
					"E"     ,;  //Tipo de Operação
					""      ,;  //Campo
					""      ,;  //Conteudo anterior
					_cMens  ,;  //Conteudo Alterado
					""       ;  //Conteudo Titulo
					})

					(_cAlias)->(DBSkip())

				else

					If !oModelcnh:IsInserted()

						For x := 1 To Len(aCampos)

							cCampoatu := aCampos[x][1]

							IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcnh:GetValue(cCampoatu)) <> "U"

								IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcnh:GetValue(cCampoatu)

									If ValType(oModelcnh:GetValue(cCampoatu)) == "N"

										//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										//_cVar2 := cValToChar(oModelcnh:GetValue(cCampoatu))

										_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
										_cvar2 := AllTrim(Transform((oModelcnh:GetValue(cCampoatu)),X3PICTURE(cCampoatu)))

									ElseIf ValType(oModelcnh:GetValue(cCampoatu)) == "D"

										_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := DtoC(oModelcnh:GetValue(cCampoatu))

									ElseIf ValType(oModelcnh:GetValue(cCampoatu)) == "L"

										_cVar1 := "Falso"
										_cVar2 := "Verdadeiro"

									ElseIf ValType(cCampoatu) == "L"

										_cVar1 := "Verdadeiro"
										_cVar2 := "Falso"

									Else
										_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := AllTrim(oModelcnh:GetValue(cCampoatu))
									Endif

									_NumReg := (_cAlias)->(RecNo())
									_cMens  := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

									AAdd( _aMens,{  _cMens,;
										""                  ,;  //numero do item
									_NumReg            , ;  //Registro do item
									"A"                , ;  //Tipo de Operação
									cCampoatu          , ;  //Campo
									_cVar1             , ;  //Conteudo anterior
									_cVar2             , ;  //Conteudo Alterado
									RetTitle(cCampoatu)  ;  //Conteudo Titulo
									})
								Endif
							Endif
						Next

						(_cAlias)->(DBSkip())
					Else

						_cMens  := "Inclusão de uma nova multa/bonificação: "+AllTrim(oModelcnh:GetValue("CNH_CODIGO"))

						AAdd( _aMens,{  _cMens     ,;
							""         ,;  //numero do item
						0          ,;  //Registro do item
						"A"        ,;  //Tipo de Operação
						""         ,;  //Campo
						""         ,;  //Conteudo anterior
						_cMens     ,;  //Conteudo Alterado
						""          ;  //Conteudo Titulo
						})
					Endif
				Endif
			Next
		EndDo
	Endif

	// FIM - Verifica alterações no GRID MULTAS/BONIFICACOES - Tabela CNH

	//INICIO - Verifica alterações no GRID Mult naturezas - Tabela CXO

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CXO"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(2))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CXO->(CXO_FILIAL+CXO_CONTRA+CXO_REVISA) == cNumFil + cNumct + cRevisa

			//Percorrendo a grid
			For nGrid := 1 To oModelcxo:Length()

				x := 0

				//Posicionando na linha atual do grid
				oModelcxo:GoLine(nGrid)

				If oModelcxo:IsDeleted()

					_NumReg := (_cAlias)->(RecNo())
					_cMens  := "Exclusão de uma mult. natureza: "+AllTrim(oModelcxo:GetValue("CXO_NATURE"))

					AAdd( _aMens,{  _cMens  ,;
						""      ,;  //numero do item
					_NumReg ,;  //Registro do item
					"E"     ,;  //Tipo de Operação
					""      ,;  //Campo
					""      ,;  //Conteudo anterior
					_cMens  ,;  //Conteudo Alterado
					""       ;  //Conteudo Titulo
					})

					(_cAlias)->(DBSkip())

				else

					If !oModelcxo:IsInserted()

						For x := 1 To Len(aCampos)

							cCampoatu := aCampos[x][1]

							IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcxo:GetValue(cCampoatu)) <> "U"

								IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcxo:GetValue(cCampoatu)

									If ValType(oModelcxo:GetValue(cCampoatu)) == "N"

										//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										//_cVar2 := cValToChar(oModelcxo:GetValue(cCampoatu))

										_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
										_cvar2 := AllTrim(Transform((oModelcxo:GetValue(cCampoatu)),X3PICTURE(cCampoatu)))

									ElseIf ValType(oModelcxo:GetValue(cCampoatu)) == "D"

										_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := DtoC(oModelcxo:GetValue(cCampoatu))

									ElseIf ValType(oModelcxo:GetValue(cCampoatu)) == "L"

										_cVar1 := "Falso"
										_cVar2 := "Verdadeiro"

									ElseIf ValType(cCampoatu) == "L"

										_cVar1 := "Verdadeiro"
										_cVar2 := "Falso"

									Else
										_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := AllTrim(oModelcxo:GetValue(cCampoatu))
									Endif

									_ItemGrd := AllTrim(oModelcxo:GetValue("CXO_ITEM"))
									_NumReg  := (_cAlias)->(RecNo())
									_cMens   := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

									AAdd( _aMens,{  _cMens,;
										_ItemGrd            ,;  //numero do item
									_NumReg            , ;  //Registro do item
									"A"                , ;  //Tipo de Operação
									cCampoatu          , ;  //Campo
									_cVar1             , ;  //Conteudo anterior
									_cVar2             , ;  //Conteudo Alterado
									RetTitle(cCampoatu)  ;  //Conteudo Titulo
									})
								Endif
							Endif
						Next

						(_cAlias)->(DBSkip())
					Else

						_ItemGrd := AllTrim(oModelcxo:GetValue("CXO_ITEM"))
						_cMens  := "Inclusão de uma mult. natureza: "+AllTrim(oModelcxo:GetValue("CXO_NATURE"))

						AAdd( _aMens,{  _cMens     ,;
							_ItemGrd   ,;  //numero do item
						0          ,;  //Registro do item
						"A"        ,;  //Tipo de Operação
						""         ,;  //Campo
						""         ,;  //Conteudo anterior
						_cMens     ,;  //Conteudo Alterado
						""          ;  //Conteudo Titulo
						})
					Endif
				Endif
			Next
		EndDo
	Endif

	// FIM - Verifica alterações no GRID GRID Mult naturezas - Tabela CXO

	//INICIO - Verifica alterações no GRID Distrib de Naturezas em CC - Tabela CXP

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CXP"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	(_cAlias)->(DbSetOrder(2))
	DbSelectArea(_cAlias)
	IF Dbseek(xFilial(_cAlias) + cNumct + cRevisa)
		While !(_cAlias)->( Eof() ) .AND. CXP->(CXP_FILIAL+CXP_CONTRA+CXP_REVISA) == cNumFil + cNumct + cRevisa

			//Percorrendo a grid
			For nGrid := 1 To oModelcxp:Length()

				x := 0

				//Posicionando na linha atual do grid
				oModelcxp:GoLine(nGrid)

				If oModelcxp:IsDeleted()

					_NumReg := (_cAlias)->(RecNo())
					_cMens  := "Exclusão de um CC: "+AllTrim(oModelcxp:GetValue("CXP_CC"))

					AAdd( _aMens,{  _cMens  ,;
						""      ,;  //numero do item
					_NumReg ,;  //Registro do item
					"E"     ,;  //Tipo de Operação
					""      ,;  //Campo
					""      ,;  //Conteudo anterior
					_cMens  ,;  //Conteudo Alterado
					""       ;  //Conteudo Titulo
					})

					(_cAlias)->(DBSkip())

				else

					If !oModelcxp:IsInserted()

						For x := 1 To Len(aCampos)

							cCampoatu := aCampos[x][1]

							IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcxp:GetValue(cCampoatu)) <> "U"

								IF  (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcxp:GetValue(cCampoatu)

									If ValType(oModelcxp:GetValue(cCampoatu)) == "N"

										//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										//_cVar2 := cValToChar(oModelcxp:GetValue(cCampoatu))

										_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
										_cvar2 := AllTrim(Transform((oModelcxp:GetValue(cCampoatu)),X3PICTURE(cCampoatu)))

									ElseIf ValType(oModelcxp:GetValue(cCampoatu)) == "D"

										_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := DtoC(oModelcxp:GetValue(cCampoatu))

									ElseIf ValType(oModelcxp:GetValue(cCampoatu)) == "L"

										_cVar1 := "Falso"
										_cVar2 := "Verdadeiro"

									ElseIf ValType(cCampoatu) == "L"

										_cVar1 := "Verdadeiro"
										_cVar2 := "Falso"

									Else
										_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
										_cVar2 := AllTrim(oModelcxp:GetValue(cCampoatu))
									Endif

									_ItemGrd := AllTrim(oModelcxp:GetValue("CXP_ITEM"))
									_NumReg  := (_cAlias)->(RecNo())
									_cMens   := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

									AAdd( _aMens,{  _cMens,;
										_ItemGrd            ,;  //numero do item
									_NumReg            , ;  //Registro do item
									"A"                , ;  //Tipo de Operação
									cCampoatu          , ;  //Campo
									_cVar1             , ;  //Conteudo anterior
									_cVar2             , ;  //Conteudo Alterado
									RetTitle(cCampoatu)  ;  //Conteudo Titulo
									})
								Endif
							Endif
						Next

						(_cAlias)->(DBSkip())
					Else

						_ItemGrd := AllTrim(oModelcxp:GetValue("CXP_ITEM"))
						_cMens   := "Inclusão de um CC: "+AllTrim(oModelcxp:GetValue("CXP_CC"))

						AAdd( _aMens,{  _cMens     ,;
							_ItemGrd   ,;  //numero do item
						0          ,;  //Registro do item
						"A"        ,;  //Tipo de Operação
						""         ,;  //Campo
						""         ,;  //Conteudo anterior
						_cMens     ,;  //Conteudo Alterado
						""          ;  //Conteudo Titulo
						})
					Endif
				Endif
			Next
		EndDo
	Endif

	// FIM - Verifica alterações no GRID GRID Distrib de Naturezas em CC - Tabela CXP

	//INICIO - Verifica alterações no GRID RATEIO ITENS DO CONTRATO - Tabela CNZ

	SX3->(DbSetOrder(1))
	DbSelectArea("SX3")

	_cAlias := "CNZ"

	aCampos := {}
	nGrid   := 0

	IF SX3->( dbSeek( (_cAlias) ) )

		While !SX3->( Eof() ) .AND. X3_ARQUIVO  == _cAlias

			If CpoUsado(X3_CAMPO) .AND. ! ALLTRIM(X3_CAMPO) $ cCposFora

				AADD(aCampos,{SX3->X3_CAMPO})

			Endif

			SX3->(DBSkip())

		Enddo
	Endif

	cFilCNZ := XFILIAL( _cAlias)
	(_cAlias)->(DbSetOrder(1))
	DbSelectArea(_cAlias)

	//Percorrendo a grid
	For nGrid := 1 To oModelcnz:Length()

		x := 0
		//Posicionando na linha atual do grid
		oModelcnz:GoLine(nGrid)
		If oModelcnz:GetValue("CNZ_PERC") > 0
			If oModelcnz:IsDeleted()

				_NumReg := (_cAlias)->(RecNo())
				_cMens  := "Exclusão de um item de rateio: "+AllTrim(oModelcnz:GetValue("CNZ_ITEM"))

				AAdd( _aMens,{  _cMens  ,;
					""      ,;  //numero do item
				_NumReg ,;  //Registro do item
				"E"     ,;  //Tipo de Operação
				""      ,;  //Campo
				""      ,;  //Conteudo anterior
				_cMens  ,;  //Conteudo Alterado
				""       ;  //Conteudo Titulo
				})

				(_cAlias)->(DBSkip())

			else

				If !oModelcnz:IsInserted()      // Alteração

					For x := 1 To Len(aCampos)

						cCampoatu := aCampos[x][1]
						_ItemGrd := AllTrim(oModelcnz:GetValue("CNZ_ITEM"))
						(_cAlias)->(Dbseek( cFilCNZ + cNumct + cRevisa + _ItemGrd))    // Primeiro item
						IF ValType((_cAlias)->(FieldGet(FieldPos(cCampoatu)))) <> "U" .AND. ValType(oModelcnz:GetValue(cCampoatu)) <> "U"

							IF (_cAlias)->(FieldGet(FieldPos(cCampoatu))) <> oModelcnz:GetValue(cCampoatu)

								If ValType(oModelcnz:GetValue(cCampoatu)) == "N"

									//_cVar1 := cValToChar((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
									//_cVar2 := cValToChar(oModelcnz:GetValue(cCampoatu))

									_cvar1 := AllTrim(Transform((_cAlias)->(FieldGet(FieldPos(cCampoatu))),X3PICTURE(cCampoatu)))
									_cvar2 := AllTrim(Transform((oModelcnz:GetValue(cCampoatu)),X3PICTURE(cCampoatu)))

								ElseIf ValType(oModelcnz:GetValue(cCampoatu)) == "D"

									_cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
									_cVar2 := DtoC(oModelcnz:GetValue(cCampoatu))

								ElseIf ValType(oModelcnz:GetValue(cCampoatu)) == "L"

									_cVar1 := "Falso"
									_cVar2 := "Verdadeiro"

								ElseIf ValType(cCampoatu) == "L"

									_cVar1 := "Verdadeiro"
									_cVar2 := "Falso"

								Else
									_cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(cCampoatu))))
									_cVar2 := AllTrim(oModelcnz:GetValue(cCampoatu))
								Endif

								_NumReg  := (_cAlias)->(RecNo())
								_cMens   := "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

								AAdd( _aMens,{  _cMens,;
									_ItemGrd            ,;  //numero do item
								_NumReg            , ;  //Registro do item
								"A"                , ;  //Tipo de Operação
								cCampoatu          , ;  //Campo
								_cVar1             , ;  //Conteudo anterior
								_cVar2             , ;  //Conteudo Alterado
								RetTitle(cCampoatu)  ;  //Conteudo Titulo
								})
							Endif
						Endif
					Next
				Else

					_ItemGrd := AllTrim(oModelcnz:GetValue("CNZ_ITEM"))
					_cMens   := "Inclusão de um item de rateio: "+AllTrim(oModelcnz:GetValue("CNZ_ITEM"))

					AAdd( _aMens,{  _cMens     ,;
						_ItemGrd   ,;  //numero do item
					0          ,;  //Registro do item
					"A"        ,;  //Tipo de Operação
					""         ,;  //Campo
					""         ,;  //Conteudo anterior
					_cMens     ,;  //Conteudo Alterado
					""          ;  //Conteudo Titulo
					})
				Endif
			Endif
		EndIF
	Next
	//EndDo
	//Endif

	// FIM - Verifica alterações no GRID RATEIO ITENS DO CONTRATO - Tabela CNZ

	If Len(_aMens) > 0
		U_ApvAudiF15(_aMens, cNumct, "CT", .F., cMotivo/*_cMemo*/,.T.)
	Endif

Return Nil

/*/{Protheus.doc} RetUltRevi
Retorna o numero da revisão anterior ao contrato/revisão atual
@type function
@version 12.1.2210
@author Renato B
@since 26/11/2025
/*/
Static Function RetUltRevi( cNumct, cRevisa)

	Local cQryTmp       := ""       as character
	Local _cRetRevisa   as character

	cQryTmp += "SELECT MAX(CN9_REVISA) AS ULTREVISA FROM " + RetSqlname("CN9")+" CN9 " +CRLF
	cQryTmp += "WHERE CN9_FILIAL = ? AND CN9_NUMERO = ? AND CN9_REVISA <> ? AND CN9.D_E_L_E_T_ = ? " +CRLF
	cQryTmp := ChangeQuery(cQryTmp)
	If Empty(_cRetRevisa := MPSysExecScalar(cQryTmp, 'ULTREVISA', {XFILIAL("CN9"), cNumCt, cRevisa, ' '}))
		_cRetRevisa := Space(TamSX3("CN9_REVISA")[1])
	Endif

Return _cRetRevisa
