#Include 'Rwmake.ch'
#Include 'TopConn.ch'

#DEFINE cFONT   '<b><font size="3" color="blue"><b>'
#DEFINE cALERT  '<b><font size="3" color="red"><b>'
#DEFINE cNOFONT '</b></font></b></u>'
#DEFINE CRLF chr(13) + chr(10)  

/*/{Protheus.doc} MT110TOK
// Validacao dos campos customizados no TudoOk da Solicitacao de Compras
@author Rodrigo Moraes
@since 	16/12/2018
@version 1.0
@return ${return}, ${return_description}
@obs	
@history    DAC - 28/02/2020 	Ajustado para a chamada de novas funcionalidades
								Mantida as chamadas e funcionalidades anteriores criada ums static function 
								para separar da chamada principal
@type function
/*/

User Function MT110TOK()

	Local _aArea  	:= GetArea()
	Local _lRet 	:= .T.

	//Private _Logic := .F.
	
	//Ajuste referente ao GAP091 -------------------------------------------
	Public cCodCompr //Variável do campo C1_CODCOMP Código do comprador.

		If !Empty(cCodCompr) .and. _lRet .and. FindFunction("U_ZCOMF055")
			//_Logic := .T.
			_lRet := U_ZCOMF055(cCodCompr)
	
		EndIf
		//Fim dos ajustes referente ao GAP091 -------------------------------------------	

		//Local  _nOpc      := If(INCLUI,3, ;
		//					 IF(ALTERA,4, ;
		//					 5) )

		//funcionalidade validar produtos de importação
		// valida Tipo de Importacao, caso náo seja produto de importacao
		// inibido conforme solicitação do DAC   _lRet := VLDI110TOK()
		
		//	Verifica se CENTO DE CUSTO, ITEM CONTÁBIL CLASSE DE VALOR estão preenchidos, 
		//	ou há rateio do item DA SOLICITAÇÃO
		If _lRet .and. FindFunction("U_ZCOMF010")
			_lRet := U_ZCOMF010()
		Endif
		
		If _lRet .and. FindFunction("U_ZCOMF003")
			_lRet := U_ZCF003SCVD()
		Endif

		//Gravar dados para auditoria
		//If _lRet  .and. FindFunction("U_ZCOMF015")
		//	_lRet := U_ZCOMF015( "SC" /*Doc*/,_nOpc, /*indica se devve mostrar somente a tela*/)
		//Endif

		If _lRet
			_lRet := VldAcols()
		EndIf

	RestArea(_aArea)

Return _lRet

/*/{Protheus.doc} VldAcols
Validação completa do Acols. Passa em todas as linhas não deletadas.

@author		Rafael Riego
@since		21/10/2025
@return		logical, verdadeiro caso seja totalmente validado
@type		Static Function
/*/
Static Function VldAcols() As Logical

	Local aArea			As Array
	Local lOk			As Logical
	Local nLinha		As Numeric
	Local nPosCC		As Numeric
	Local nPosRateio	As Numeric

    aArea 		:= {SC1->(GetArea()), GetArea()}
	lOk			:= .T.
	nPosCC		:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C1_CC"})
	nPosRateio	:= AScan(aHeader, {|cabecalho| AllTrim(cabecalho[2]) == "C1_RATEIO"})

	For nLinha := 1 To Len(aCols)
		//ignora linhas deletadas
		If GdDeleted(nLinha)
			Loop
		EndIf

		//Valida todos os centros de custo linha a linha
		If aCols[nLinha][nPosRateio] != "1" .And. !(lOk := U_CMVDCOM02(aCols[nLinha][nPosCC], .T.))
			Exit
		EndIf
		//ATENÇÃO: Não adiciona código "solto" nessa função!
		//Adicionar validações abaixo seguindo a seguinte estrutura:
		/*
		If !(lOK := SuaFuncao())
			Exit
		EndIf
		*/
	Next nLinha

	AEval(aArea, {|area| RestArea(area)})

Return lOk

//Funcao para validação
/*Static Function	VLDI110TOK()

	Local lRet    := .T.
	Local nPosCI  := aScan(aHeader,{|x| AllTrim(x[2]) == 'C1_CORINT'})
	Local nPosCE  := aScan(aHeader,{|x| AllTrim(x[2]) == 'C1_COREXT'})
	Local nPosOT  := aScan(aHeader,{|x| AllTrim(x[2]) == 'C1_OPCION'})
	Local nPosIM  := aScan(aHeader,{|x| AllTrim(x[2]) == 'C1_IMPORT'})
	Local i 

	DbSelectArea("ZZ8")
	Dbsetorder(1)
	DbSelectArea("SC1")
	Dbsetorder(1)
	For i = 1 to len(acols)
		//caso deletado não utilizar
		if GDdeleted(i)
			Loop
		Endif

		If Type("cTpImp") <> "C"
			Return lRet
		Endif 

		// -- Se o produto for do tipo Importacao, deixa o campos Tp Import como obrigatorio
		if aCols[i][nPosIM] == 'S'  .and. empty(cTpImp)
			lRet := .F.
			MsgAlert(cALERT+'Atenção'+cFONT+;
					'<br><br>O campo Tp Import é obrigatório para este Tipo de Solicitação<br>'+;
					'Favor faça o preenchimento correto deste campo.'+cNOFONT,"Tipo de Importação")
			Return lRet
		Endif

		If !ZZ8->(DbSeek(xFilial("ZZ8")+cTpImp))
			Loop
		Endif
		
		if ZZ8->ZZ8_CORINT == "1" .And. empty(aCols[i][nPosCI])
			lRet := .F.
			MsgAlert(cALERT+'Atenção'+cFONT+;
			'<br><br>O campo COR INTERNA é obrigatório para este Tipo de Importação<br>'+;
			'Favor faça o preenchimento correto deste campo.'+cNOFONT,"Tipo de Importação")
			Return lRet
		Endif

		If ZZ8->ZZ8_COREXT == "1" .And. empty(aCols[i][nPosCE])
			lRet := .F.
			MsgAlert(cALERT+'Atenção'+cFONT+;
			'<br><br>O campo COR EXTERNA é obrigatório para este Tipo de Importação<br>'+;
			'Favor faça o preenchimento correto deste campo.'+cNOFONT,"Tipo de Importação")
			Return lRet
		Endif

		If ZZ8->ZZ8_OPCION == "1" .And. empty(aCols[i][nPosOT])
			lRet := .F.
			MsgAlert(cALERT+'Atenção'+cFONT+;
			'<br><br>O campo OPCIONAIS é obrigatório para este Tipo de Importação<br>'+;
			'Favor faça o preenchimento correto deste campo.'+cNOFONT,"Tipo de Importação")
			Return lRet
        Endif

	Next i

Return lRet*/
