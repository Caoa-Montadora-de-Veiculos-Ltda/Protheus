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

	Local aArea			:= 	FWGetArea()
	Local _cGrpPec		:= 	AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA

	Local _lHValNat		:=	SuperGetMV("CMV_XVALNA" , ,.T.) 	//Habilita a Validaï¿½ï¿½o da Natureza Financeira .T. ou .F. 
																//criar o parametro e modo EXCLUSIVO para cada Filial

	Local _cTipSapDv	:=	SuperGetMV("CMV_XSAPDV" , ,'DV') 	//Colocar os tipos de Devoluï¿½ï¿½o que estï¿½o presentes no SAP, caso tenha mais que um tipo no SAP de devoluï¿½ï¿½o colocar separado por pipeline |
	
	Local cNatureza		:=	MaFisRet(, "NF_NATUREZA")			//https://tdn.totvs.com/display/public/PROT/MT103IPC+-+Atualiza+campos+customizados+no+Documento+de+Entrada
    Local aCampos		:= 	{"ED_XTIPO"}
    Local aBusca		:= 	{}
    Local aDefault		:=	{""}

	Local nPCodPro		:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_COD"})
	Local nPTes			:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_TES"})
	Local nPCodIte		:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_ITEM"})

	Local nPNfOrig		:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_NFORI"})
	Local nPIteOri		:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_ITEMORI"})
	Local nPSerOri		:= aScan(aHeader,{|x| AllTrim(x[2])=="D1_SERIORI"})

	Local nXi			:=	0

	Local _lRet			:= .T.

	If ( AllTrim(FWCodFil()) $ _cGrpPec ) // GAP474 - FRANCO DA ROCHA
		Begin Sequence
			//Verificar validade Inmetro
			If FunName() = "MATA103"
				_lRet := U_ZPECF005()
			Endif
		End Sequence
	EndIf

	//Validaï¿½ï¿½o Natureza Financeira
	If _lHValNat

		//cRetTp	:=	Type(C103TIPO)	//Verifica se tem a variavel declarada
		cRetTp	:=	Type("cTipo")	//Verifica o conteudo da variavel declarada IIf(l103Inclui,CriaVar("F1_TIPO",.F.),SF1->F1_TIPO)

		If FunName() = "MATA103" .And. cRetTp == 'C'	//Se a funï¿½ï¿½o ï¿½ MATA103 e se a variavel existe

			If	cTipo	== 'D'	// Se o tipo da Nota for devoluï¿½ï¿½o
				If .Not.Empty(cNatureza)
					cNatureza 	:=	Substr(cNatureza,1,TamSX3("ED_CODIGO")[1])	
					aBusca 		:=	GetAdvFVal("SED", aCampos, FWXFILIAL('SED') + cNatureza, 1, aDefault)
					cTipNat		:=	aBusca[1]

					//Necessï¿½rio informar no parametro quais ou qual os tipo de definido no SAP de devoluï¿½ï¿½o defnido no campo ED_XTIPO
					If 	.Not. cTipNat $ _cTipSapDv
						_lRet := .F.
						FWAlertInfo("Natureza " + cNatureza + " Tipo " + cTipNat +". Nao pode ser usada, pois seu Tipo nao e uma Devolucao. Aba: DUPLICATAS", "Natureza Invalida")
					Endif
/*				Else
					cMensagem := "Voce realmente deseja prosseguir com a Natureza Finceira em BRANCO? Aba: DUPLICATAS"
					If FWAlertYesNo(cMensagem, "Natureza Em branco")
						_lRet := .T.
					Else
						_lRet := .F.
					EndIf*/
				Endif

				If _lRet
					For nXi := 1 to Len(aCols)
  						// Verifica se esta deletado
						IF .Not.acols[nXi, len(aCols[nXi])]

							//Verifica se a TES de DEVOLUï¿½ï¿½O gera Duplicata
							_cTes		:= 	aCols[nXi,nPTes]
							_cTesDev	:=	Posicione("SF4", 1, FwXfilial('SF4') + _cTes, "F4_DUPLIC")	//F4_FILIAL+F4_CODIGO  S - para gerar duplicata 

							_cCodPro    := 	aCols[nXi,nPCodPro]
							_cItePro    := 	aCols[nXi,nPCodIte]
	
							_cNfOrig	:= 	aCols[nXi,nPNfOrig]
							_cSerOri	:= 	aCols[nXi,nPSerOri]
							_cIteOri	:= 	aCols[nXi,nPIteOri]

							If _cTesDev == 'S' .And. Empty(cNatureza)
								_lRet := .F.
								cMensagem :=  "Natureza Financeira em BRANCO. Necessário informar pois essa TES integra com o financeiro."+ Chr(13)+Chr(10) +;
											  "Produto          " + _cCodPro + Chr(13)+Chr(10) +;
											  "Item do Produto  " + _cItePro + Chr(13)+Chr(10) +;
											  "TES Devolucao    " + _cTes
								FWAlertInfo(cMensagem, "Natureza Em branco")
								Exit
							Endif

							_cTesD2	:=	""
							_cTesD2	:=	Posicione("SD2", 3, FwXfilial('SD2') + _cNfOrig + _cSerOri + cA100For + cLoja + _cCodPro + _cIteOri, "D2_TES")	//Pegar a TES da Nota Fiscal de Origem 

							If !Empty(_cTesD2)
								//Verifica se a TES gera Duplicata Origem
								_cTesOri	:=	Posicione("SF4", 1, FwXfilial('SF4') + _cTesD2 , "F4_DUPLIC")	//F4_FILIAL+F4_CODIGO  S - para gerar duplicata 

								//Valida se a TES de DEVOLUï¿½ï¿½O gerar Duplicata, bem como, pega a TES ORIGEM se tambï¿½m gera
								//Deve haver esse testes pois, se a origem gerou duplicata, tambï¿½m a devoluï¿½ï¿½o deve gerar
								If _cTesOri <> _cTesDev
									cMensagem := 	"A TES " + _cTes   + " de Devolucao. Gera Duplicata = " + _cTesDev + Chr(13)+Chr(10) +;
													"A TES " + _cTesD2 + " de Origem.    Gera Duplicata = " + _cTesOri + Chr(13)+Chr(10) +;
													"Nota Origem " + _cNfOrig + " Serie Origem " + _cSerOri + Chr(13)+Chr(10) +;
													"Teremos inconsistencia na integracao do SAP." + Chr(13)+Chr(10) +;
													"Produto Divergente         " + _cCodPro + Chr(13)+Chr(10) +;
													"Item do Produto Divergente " + _cItePro + Chr(13)+Chr(10) +;
													"Deseja Prosseguir?"
				    				If FWAlertYesNo(cMensagem, "TES Origem/Atual Divergentes")
        								_lRet := .T.
    								Else
										_lRet := .F.
										Exit
    								EndIf
								Endif
							Endif
						Endif
					Next
				Endif
			Endif
		Endif
	Endif

    FWRestArea(aArea)

Return(_lRet)
