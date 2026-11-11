#include 'protheus.ch'
#include 'parmtype.ch'

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ³CMVFAT01   º Autor ³ TOTVS             º Data ³  16/05/19   º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDescricao ³ Função para Gravar a Forma de Pagamento no SE1             º±±
±±º          ³ E4_XFORMA                                                  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³ CAOA                                                       º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

User Function CMVFAT01(xBanco, xAgencia, xConta, xSubCt, lSetup, xCondPG)

Local aArea   := GetArea()	
Local cDoc    := SF2->F2_DOC
Local cSerie  := SF2->F2_SERIE
Local cCliente:= SF2->F2_CLIENTE
Local cLoja   := SF2->F2_LOJA
Local cTipo   := SF2->F2_TIPO
Local cCond	  := SF2->F2_COND
Local cCodPag := Posicione("SE4",1,xFilial("SE4")+SF2->F2_COND,"E4_XFORMA")
Local cPrefOr := SF2->F2_PREFORI
Local aAreaSE1:= {}   
Local cParabco:= AllTrim(SuperGetMv("CAOA_PRBCO", .F., ""))			//As CHARACTER
Local ccONDOG := AllTrim(SuperGetMv("CAOA_CONOG", .F., ""))	//As CHARACTER //cONDIGCAO DE PAGAMENTO PARA GERACAO DE BOLETO PELO SIGAVEI E SIGAPEC
Local nPos    := 1
Local aDados  := {}
Local aDadosBCO := ""
Default	xBanco   := ""
Default	xAgencia := ""
Default	xConta   := ""
Default	xSubCt   := ""
Default lSetup   := .F.
Default xCondPG  := ""
     
aDadosBCO:= StrTokarr2( cParabco, "|") 
aEval(aDadosBCO, {|x|   AAdd(aDados, StrTokArr2(x, ";")) })  
nPos := aScan(aDados,{|x|x[7] == cCond })

If nPos > 0 //!Empty(cParabco) 
	//aDadosBCO:= StrTokarr2( cParabco, ";")  //INFORMACOES DO: //1 - BANCO //2 - AGENCIA //3 - DIGITO AGENCIA //4 - CONTA //5 - DIGITO CONTA //6 - SUBCONTA
	xBanco   := Padr(aDados[ nPos, 1 ], GetSx3Cache('EE_CODIGO'  , 'X3_TAMANHO') ) 
	xAgencia := Padr(aDados[ nPos, 2 ], GetSx3Cache('EE_AGENCIA' , 'X3_TAMANHO') )
	xConta   := Padr(aDados[ nPos, 4 ], GetSx3Cache('EE_CONTA'   , 'X3_TAMANHO') )
	xSubCt   := Padr(aDados[ nPos, 6 ], GetSx3Cache('EE_SUBCTA'  , 'X3_TAMANHO') )
	xCondPG  := Padr(aDados[ nPos, 7 ], GetSx3Cache('F2_COND'    , 'X3_TAMANHO') )
Endif

DbSelectArea("SEE")
SEE->(DbSetOrder(1))

If !DbSeek(xFilial("SEE")+xBanco+xAgencia+xConta+xSubCt)

	Aviso(OemToAnsi("ATENCAO"),OemToAnsi("Nao localizado os parametros do Banco, nao sera gerado o boleto "),{"OK"})

Else
	//Geração dos boletos para os títulos do tipo NIP, onde a forma de pagamento é definida na condição de pagamento do título.
	//Apenas se a função tiver sido chamada pelo SIGAVEI ou SIGAPEC.
	//If (isInCallStack("VEIA060") .OR. /*isInCallStack("U_ZPECF013") .or.*/ isInCallStack("MATA410")) .And. xCondPG $ cCONDOG
	If (isInCallStack("VEIA060") .OR. isInCallStack("MATA410")) .And. xCondPG $ cCONDOG
		U_RF01B062(xBanco,xAgencia,xConta,xSubCt,lSetup,cDoc,cDoc,cSerie,xFilial("SE1")+cSerie+cDoc /*cCliente+cLoja+cSerie+cDoc*/,.T.)
	Endif

EndIf

If cTipo $ "NIP" .And. Empty(cPrefOr)   
	
	dbSelectArea("SE1")
	aAreaSE1 := GetArea()
	SE1->(DbSetOrder(2))
	SE1->(DBGoTop())

	If SE1->(dbSeek(xFilial("SE1")+cCliente+cLoja+cSerie+cDoc))

		While !LockByName("CMVFAT01", .T., .T.)
			nX := 3000
			Sleep(nX)
		EndDo
		
		While SE1->(!Eof()) ;
			.And. SE1->(E1_FILIAL+E1_CLIENTE+E1_LOJA+E1_PREFIXO+E1_NUM) == xFilial("SE1")+cCliente+cLoja+cSerie+cDoc

			If SE1->E1_PREFORI == "VEI"
				SE1->(dbskip())	
				Loop
			EndIf

			RecLock("SE1",.F.)
				SE1->E1_XFORMA := cCodPag	
			SE1->(MsUnlock())

			If (isInCallStack("U_ZPECF013") .OR. isInCallStack("MATA410")) .And. xCondPG $ cCONDOG
				U_fGetNUmBco(.T.,.F.)
			EndIf

			SE1->(dbskip())

		Enddo

		UnLockByName("CMVFAT01", .T., .T.)

	Endif

	RestArea(aAreaSE1)
Endif


RestArea(aArea)

Return
