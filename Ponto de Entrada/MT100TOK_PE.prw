#Include 'Rwmake.ch'
#Include 'TopConn.ch'

#DEFINE cFONT   '<b><font size="3" color="blue"><b>'
#DEFINE cALERT  '<b><font size="3" color="red"><b>'
#DEFINE cNOFONT '</b></font></b></u>'

/*/{Protheus.doc} MT100TOK
@author A.Carlos
@since 	01/10/2021
@version 1.0
@return ${return}, ${return_description}
@obs	
@history    Validar certificado Inmetro
@type function
/*/

User Function MT100TOK()

	Local aArea	  	:= FwGetArea()
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA
	Local cAliasSF1 := ''
	Local nPVal     := aScan(aHeader,{|x| Upper(Alltrim(x[2])) == "D1_TOTAL" })
	Local nNext		:= 0
	Local nValNf	:= 0
	Local lJob		:= Select('SX2') == 0 .Or. IsBlind()
	Local lRet		:= .T.

	/*
	1.	Chamado 000472 - O Tratamento de duplicidade não deve ser executado quando a inclusão for feita via MATA910 - Documento de Entrada
		Logo se for chamado pelo MATA920 - Documento de Saída também não deve executar o tratamento.
	2.	Tratativa referente ao GAP ID 130 Importação de Xml de notas de saida incluida pelo MATA920
	*/
	If FWIsInCallStack('MATA920') .Or. FWIsInCallStack('U_CA07XNFA')
		FwRestArea(aArea)
		Return(.T.)
	EndIf

	//Computo o valor total da NF para comparar o valor
	For nNext := 1 To Len(aCols)
		If !GdDeleted(nNext)
			nValNf+= aCols[nNext, nPVal]
		EndIf
	Next

	lRet := fBuscaSE2(nValNf)

	//Só Valida caso não seja JOB
	If lRet .And. !lJob
		// Query para verificar duplicidade
		cQuery:=   " SELECT SF1.F1_DOC, SUM(SD1.D1_TOTAL) AS TOTAL, SF1.R_E_C_N_O_ AS RECNOSF1  " + CRLF
		cQuery+= 	"  FROM "+ RetSqlName("SF1") + " SF1   " + CRLF
		cQuery+= 	"  JOIN "+ RetSqlName("SD1") + " SD1   " + CRLF
		cQuery+= 	"    ON SF1.F1_FILIAL  = SD1.D1_FILIAL " + CRLF
		cQuery+= 	"   AND SF1.F1_DOC     = SD1.D1_DOC    " + CRLF
		cQuery+= 	"   AND SF1.F1_SERIE   = SD1.D1_SERIE  " + CRLF
		cQuery+=	"   AND SD1.D_E_L_E_T_ = ' '           " + CRLF
		//cQuery+= 	"  JOIN "+ RetSqlName("SE2 ") + " SE2  " + CRLF
		//cQuery+= 	"    ON SF1.F1_FILIAL = SE2.E2_FILIAL  " + CRLF
		//cQuery+=  "   AND SE2.D_E_L_E_T_ = ' ' 		   " + CRLF
		//cQuery+=  "   AND SF1.F1_SERIE   = SE2.E2_PREFIXO" + CRLF
		//cQuery+=  "   AND SF1.F1_DOC     = SE2.E2_NUM    " + CRLF
		//cQuery+=  "   AND SF1.F1_FORNECE = SE2.E2_FORNECE" + CRLF
		//cQuery+=  "   AND SF1.F1_LOJA    = SE2.E2_LOJA   " + CRLF
		cQuery+=	" WHERE SF1.F1_FILIAL  = '" + xFilial("SF1") + "' "	+ CRLF
		cQuery+=	"   AND SF1.F1_DOC     = '" + cNFiscal + "' " 		+ CRLF
		cQuery+=	"   AND SF1.F1_FORNECE = '" + cA100For + "' " 		+ CRLF
		cQuery+=	"   AND SF1.F1_LOJA    = '" + cLoja + "' " 		   	+ CRLF
		//cQuery+=	"   AND SF1.F1_SERIE   = '" + cSerie + "' "         + CRLF
		cQuery+=	"   AND SF1.F1_EMISSAO = '" + DTOS(dDEmissao) + "' "+ CRLF
		cQuery+=	"   AND SF1.D_E_L_E_T_ = ' ' " + CRLF
		cQuery+=	" GROUP BY F1_DOC, SF1.R_E_C_N_O_"

		cAliasSF1 := MPSysOpenQuery(cQuery)

		DbSelectArea((cAliasSF1))
		(cAliasSF1)->(DbGoTop())

		While (cAliasSF1)->(!Eof())

			If (cAliasSF1)->TOTAL == nValNf

				If MsgYesNo("NF já cadastrada com o mesmo Fornecedor, Valor e Data." +  CRLF + 'Deseja Visualizar a nota já existente?' , "Duplicidade Encontrada")
					U_VIEWSF1((cAliasSF1)->RECNOSF1)
					If !MsgYesNo('Deseja Prosseguir com a inclusão mesmo assim?' , "Duplicidade Encontrada")
						lRet:= .F. // Bloqueia a inclusão
					EndIf
				Else
					If !MsgYesNo("Deseja Prosseguir com a inclusão mesmo sem visualizar a NOTA possivelmente duplicada?", "Duplicidade Encontrada")
						lRet:= .F. // Bloqueia a inclusão
					EndIf
				EndIf

				Exit

			EndIf

			(cAliasSF1)->(DBSkip())

		End

		(cAliasSF1)->(DbCloseArea())

		//Caso não exista nota duplicadam, verifcar também os títulos da SE2
	EndIf	
	If lRet .And. FunName() == "MATA103" .And. AllTrim(FWCodFil()) $ _cGrpPec // GAP474 - FRANCO DA ROCHA
		Begin Sequence
			lRet := U_ZPECF005() //Verificar validade Inmetro
		End Sequence	
	EndIf	

	FwRestArea(aArea)

Return(lRet)


/*/{Protheus.doc} User Function VIEWSF1
Exemplo de função que abre uma tela em MVC
@type Function
@author RR. Melo
@since 20/11/2024
@see https://tdn.totvs.com/display/public/framework/FWExecView
@obs 
 /*/

User Function VIEWSF1(nDocF1)
	Local aArea 	:= FWGetArea()
	Local cFunBkp 	:= FunName()

	//Default nDocF1:= 0

	DbSelectArea('SF1')
	SF1->(DbSetOrder(1)) //Filial + Código
	SF1->(dbGoTo(nDocF1)) //Filial + Código

	//Se conseguir posicionar
	SetFunName("MATA100")
	FWExecView('Visualizacao Documento', 'CA02SF1', 1)
	SetFunName(cFunBkp)

	FWRestArea(aArea)
Return


/*/{Protheus.doc} Static Function fBuscaSE2
Verifica chave duplicada
@type Function
@author R. Melo
@since 20/11/2024
@obs 
 /*/
Static Function fBuscaSE2(nValNf)

	Local lRet:= .T.
	Local cQuery:= ''
	Local cAliasSE2:= ''

	Default nValNf:= 0

	// Query para verificar duplicidade
	cQuery:=   " SELECT SE2.R_E_C_N_O_ as RECNO  "			       	+ CRLF
	cQuery+= 	"  FROM  "+ RetSqlName("SE2") + " SE2"			   	+ CRLF
	cQuery+=	" WHERE E2_FILIAL  = '" + xFilial("SE2") + "' "	   	+ CRLF
	cQuery+=	"   AND E2_NUM     = '" + cNFiscal + "' " 		   	+ CRLF
	cQuery+=	"   AND E2_FORNECE = '" + cA100For + "' " 		   	+ CRLF
	cQuery+=	"   AND E2_LOJA    = '" + cLoja + "' " 		       	+ CRLF
	cQuery+=	"   AND E2_VALOR   = " 	+ cValToChar(nValNf) + " "  + CRLF
	//cQuery+=	"   AND E2_VENCTO  = '" + dVencto + "' " 		  	+ CRLF
	cQuery+=	"   AND E2_EMISSAO = '" + DTOS(dDEmissao) + "' " 	+ CRLF
	cQuery+=	"   AND D_E_L_E_T_ = ' '"
	cQuery+=	" "

	cAliasSE2 := MPSysOpenQuery(cQuery)

	DbSelectArea((cAliasSE2))
	(cAliasSE2)->(DbGoTop())

	If (cAliasSE2)->(!EOF())
		If MsgYesNo("Título já cadastrado com o mesmo Fornecedor, Valor e Data de Vencimento." +  CRLF + 'Deseja Visualizar o título?' , "Duplicidade Encontrada")
			U_VIEWSE2((cAliasSE2)->RECNO)
			If !MsgYesNo('Deseja Prosseguir com a inclusão mesmo assim?' , "Duplicidade Encontrada")
				lRet:= .F. // Bloqueia a inclusão
			Endif
		Else
			If !MsgYesNo("Deseja Prosseguir com a inclusão mesmo sem visualizar o título possivelmente duplicado?", "Duplicidade Encontrada")
				lRet:= .F. // Bloqueia a inclusão
			Endif
		Endif
	Endif

	(cAliasSE2)->(DbCloseArea())

Return lRet

