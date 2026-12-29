#Include "PROTHEUS.CH"
#Include "FWMVCDEF.CH"
#Include "RWMAKE.CH" 
#Include "TBICONN.CH"

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  F0229901  บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Tela compensa็ใo financeira automatizada 			      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/

User Function F0229901()

    Local aPergs   := {}

    Local cClitit     := Space(TamSx3("A1_COD")[1])
    Local cLojtit     := Space(TamSx3("A1_LOJA")[1])
    Local cCliCom     := Space(TamSx3("A1_COD")[1])
    Local cLojCom     := Space(TamSx3("A1_LOJA")[1])
    Local dEmisde     := FirstDate(Date())
    Local dEmisate    := LastDate(Date())
    Local dVencde     := FirstDate(Date())
    Local dVencate    := LastDate(Date())
	Local nTipo		  := 1

    Private cCont1 := ""  
    Private cCont2 := ""   

    Private cCli1   := "" // cliente blroser1, criado variavel private pois os parรmetros sรฃo assumidos por outra rotina
    Private cLCli1  := ""

    Private cComCli := ""
    Private cComLoj := ""

    Private  nDac      := 0 // controle de inclusใo

    //Adicionando os parametros do ParamBox
    aAdd(aPergs, {1, "Cliente NCC", cClitit,          "",".T.","SA1",".T.", 80,.T.})
    aAdd(aPergs, {1, "Loja NCC", cLojtit,             "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "Cliente a Compensar", cCliCom,  "",".T.","SA1",".T.", 80,.T.})
    aAdd(aPergs, {1, "Loja a Compensar", cLojCom,     "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "Emissao De",  dEmisde,    "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "Emissao At้", dEmisate,   "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "Vencimento De",  dVencde, "",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {1, "Vencimento At้", dVencate,"",".T.","",".T.", 80,.T.})
    aAdd(aPergs, {2, "Ordena็ใo",nTipo, {"1=Valor","2=Vencimento Real"},122, ".T.", .F.})
    //Se a pergunta for confirma, chama a tela
    If ParamBox(aPergs, "Informe os filtros para os Tํtulos NCC")
	
		cCli1	:= MV_PAR01			// grava como private pois os parรขmetros MV_PAR irรฃo mudar
		cLCli1	:= MV_PAR02
        cComCli := MV_PAR03 
        cComLoj := MV_PAR04

        Tela()
    EndIf

Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Tela      บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Construรงรฃo da tela principal 			                  บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Tela()

    Local oButton1
    Local oButton2
    Local oButton3
    Local oButton4

    Local oTela

    Local cIdTit
    Local cIdTit1
    Local cIdTit2
    Local cIdTit3

    Static oDlg

    //Variaveis private criadas para que possam ser enxergadas entre os 3 paineis e 4 tabelas.
    Private oPEUp   //Painel superior esquerdo
    Private oPDUp   //Painel superior direito
    Private oPDown  //Painel inferior

    Private oMark1 //Mbrowse superior esquerdo
    Private oMark2 //Mbrowse superior direito
 

    Private o1TempTable //Tabela Browse 1
    Private o2TempTable //Tabela Browse 2


    Private  cTab1    := GetNextAlias() //Tabela Browse 1
    Private  cTab2    := GetNextAlias() //Tabela Browse 2


    DEFINE MSDIALOG oDlg TITLE "compensa็ใo" FROM 000, 000  TO 1000, 2000 COLORS 0, 16777215 PIXEL
        // Monta 3 paineis
        oTela     := FWFormContainer():New( oDlg )
        cIdTit    := oTela:CreateHorizontalBox( 50 )
        cIdTit1   := oTela:CreateVerticalBox( 50,cIdTit )
        cIdTit2   := oTela:CreateVerticalBox( 50,cIdTit )
        cIdTit3   := oTela:CreateHorizontalBox( 50 )
        
        oTela:Activate( oDlg, .F. )

        //Cria os painรฉis
        oPEUp  := oTela:GetPanel( cIdTit1 )
        oPDUp  := oTela:GetPanel( cIdTit2 )
        oPDown := oTela:GetPanel( cIdTit3 )
 
        fWBrow1()
        fWBrow2()

        @ 005, 007 BUTTON oButton1 PROMPT "Da็ใo" SIZE 045, 015 OF oDlg PIXEL         ACTION NTit()   //Inclui novo Tํtulo para ser baixado por da็ใo
        @ 005, 060 BUTTON oButton2 PROMPT "Confirmar" SIZE 045, 015 OF oDlg PIXEL  ACTION ConfA()  //Confirma a sele็ใo das NCCs X NF
        @ 005, 166 BUTTON oButton3 PROMPT "Cancelar sele็ใo" SIZE 045, 015 OF oDlg PIXEL  ACTION Canc()   //Cancela a opera็ใo, zerando as tabelas 3 e 4
        @ 005, 219 BUTTON oButton4 PROMPT "Fechar" SIZE 045, 015 OF oDlg PIXEL          ACTION oDlg:End()


    ACTIVATE MSDIALOG oDlg CENTERED 

    o1TempTable:Delete()
    o2TempTable:Delete()

Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  NTit      บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Cria um novo Tํtulo a partir das NCCs selecionadas         บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function NTit()

    Local aPergs2   := {}
    Local nTotal    := 0
    Local cMarca    := oMark1:Mark()

    Local cPrefix   := Space(3)
    Local cNumero   := Space(9)
    Local cTipo     := Space(3)
    Local cNaturez  := Space(10)
    Local cXNUMATR  := Space(20)
    Local cXREFER   := Space(20)
    Local cXCODRAZ  := Space(1)
    Local cXTPSAP   := Space(3)
    Local cHist     := Space(80)
    
    If Empty(cCont1) .And. Empty(cCont2) 
            
        If MsgYesNo("Deseja criar um novo Tํtulo a partir das NCCs selecionadas? O processo serแ baixa por da็ใo!", "Confirma?")

			(cTab1)->(DbGoTop())

			While (cTab1)->(!Eof())
				If oMark1:IsMark(cMarca)
					nTotal += (cTab1)->E1_SALDO
				EndIf 
				(cTab1)->(DbSkip())
			EndDo 
			(cTab1)->(DbGoTop())

			nDac ++ // sequencial

			 //Adicionando os parametros do ParamBox
			aAdd(aPergs2, {1, "Prefixo",        cPrefix,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Numero",         cNumero,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Tipo",           cTipo,      "",".T.","05",".T." , 80,.T.})
			aAdd(aPergs2, {1, "Natureza",       cNaturez,    "",".T.","SED",".T.", 80,.T.}) //E1_NATUREZ 10
			aAdd(aPergs2, {1, "Num atrib",      cXNUMATR,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Referencia",     cXREFER,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Razใo Esp.",     cXCODRAZ,   "",".T.","ZZU",".T.", 80,.T.})
			aAdd(aPergs2, {1, "Tip Doc CAOA",   cXTPSAP,    "",".T.","ZE8",".T.", 80,.T.})
			aAdd(aPergs2, {1, "Historico",      cHist,      "",".T.","",".T."   , 80,.T.})

			//Se a pergunta for confirma, chama a tela
			If ParamBox(aPergs2, "Cliente: "+ cComCli +" Valor: "+ Alltrim(Str(nTotal)))

				cNumero := GetNum(MV_PAR01,MV_PAR02, MV_PAR03)

				RecLock(cTab2,.T.)   
					(cTab2)->OK         :=  oMark2:Mark()
					(cTab2)->E1_PREFIXO := MV_PAR01
					(cTab2)->E1_NUM     := cNumero
					(cTab2)->E1_XNUMATR := MV_PAR05
					(cTab2)->E1_XREFER  := MV_PAR06
					(cTab2)->E1_XCODRAZ := MV_PAR07
					(cTab2)->E1_XTPSAP  := MV_PAR08
					(cTab2)->E1_HIST    := AllTrim(MV_PAR09)
					(cTab2)->E1_TIPO    := MV_PAR03
					(cTab2)->E1_NATUREZ := MV_PAR04
					(cTab2)->E1_PARCELA := ""
					(cTab2)->E1_CLIENTE := cComCli  
					(cTab2)->E1_LOJA    := cComLoj 
					(cTab2)->E1_EMISSAO := Date()
					(cTab2)->E1_VENCTO  := DataValida(Date(),.T.)
					(cTab2)->E1_VENCREA := DataValida(Date(),.T.)
					(cTab2)->E1_VALOR   := nTotal
					(cTab2)->E1_SALDO   := nTotal
					(cTab2)->REC        := 0
					(cTab2)->DAC        := nDac
				(cTab2)->(MsUnLock())

				TCSqlExec("UPDATE " + o2TempTable:GetRealName() + " SET OK = '' WHERE R_E_C_N_O_ != " + cValToChar((cTab2)->(RecNo()))) 

				oMark2:Refresh(.T.)
                
                MsgAlert("Confirme a opera็ใo para baixar os tํtulos por Da็ใo","Aten็ใo")

				cCont1 := "1" // trava browse 1
				cCont2 := "1" // trava browse 2

			Else 
				Alert("Proccesso Abortado")
			EndIf           

        EndIf 
    Else 

        Alert("Existe um novo Tํtulo jแ criado, confirme a a็ใo ou cancele antes de utilizar esta fun็ใo")

    EndIf 

Return 


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  ConfA   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Confirma opera็๕es selecionadas                            บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function ConfA()
	Local cQuery   := ""

    Local cA1        
    Local cA2         

    Local aNCCs    := {}
    Local aNfs     := {}
    Local nDac     := 0
	
	Local aBNcc	   := {}
	Local nRErr	   := 0
	Local lEst	   := .F.
	Local lErro	   := .F.
	
	Local nX	   := 0

    Local nSoma1   := 0
	Local nSoma2   := 0
   // Local nTotal   := 0

    Local cPrefix  := ""
    Local cNum     := ""
    Local cParc    := ""
    Local cTipo    := ""
    Local cEmissao := ""
    Local cVenct   := ""
    Local cVencRea := 0
    Local nValor   := 0
    Local cCCli    := ""
    Local cLojC    := ""
    Local cXNUMATR := ""
    Local cXREFER  := "" 
    Local cXCODRAZ := "" 
    Local cXTPSAP  := "" 
    Local cHist    := ""  
    Local cNaturez := "" 

    Local cClient1 := ""

   
	If cCont1 <> "1" .And. cCont2 <> "1"
	
		cA1    := GetNextAlias()

		cQuery := " Select * "
		cQuery += " From "+ o1TempTable:GetRealName() + " TAB1 "
		cQuery += " Where OK = '"+ oMark1:Mark() +"' "

		DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cA1),.F.,.T.)

		If (cA1)->(!Eof())

			cClient1 := (cA1)->E1_CLIENTE

			While (cA1)->(!Eof())

				aAdd(aNCCs,(cA1)->REC) // NCC

				nSoma1 += (cA1)->E1_SALDO

				(cA1)->(DbSkip())
			EndDo
			
			cA2    := GetNextAlias()

            cQuery := " Select * "
            cQuery += " From "+ o2TempTable:GetRealName() + " TAB2 "
            cQuery += " Where OK = '"+ oMark2:Mark() +"' "

            DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cA2),.F.,.T.)

            If (cA2)->(!Eof())

                While (cA2)->(!Eof())
				
					aAdd(aNfs,(cA2)->REC) // NCC

					nSoma2 += (cA2)->E1_SALDO

					(cA2)->(DbSkip())
				EndDo
				
				If nSoma1 = nSoma2
				
					Pergunte("FIN330",.T.)
                    
                    If MaIntBxCR(3, aNfs, , aNCCs, , {.T., .F., .F., .F., .F., .F.}, , , , , nSoma2, , , , 1, {})

                        cQuery := " UPDATE "+ o1TempTable:GetRealName()
                        cQuery += " SET OK = '',STATUS = '3' "
                        cQuery += " WHERE REC in ("

                        For nX := 1 to Len(aNCCs)

                            If nX < Len(aNCCs)
                                cQuery += AllTrim(Str(aNCCs[nX])) + ", "
                            Else 
                                cQuery += AllTrim(Str(aNCCs[nX]))
                            EndIf  

                        Next nX 

                        cQuery += ")"

                        TCSqlExec(cQuery)

                        cQuery := " UPDATE "+ o2TempTable:GetRealName()
                        cQuery += " SET OK = '',STATUS = '3' "
                        cQuery += " WHERE REC in ("

                        For nX := 1 to Len(aNfs)

                            If nX < Len(aNfs)
                                cQuery += AllTrim(Str(aNfs[nX])) + ", "
                            Else 
                                cQuery += AllTrim(Str(aNfs[nX]))
                            EndIf  

                        Next nX 

                        cQuery += ")"

                        TCSqlExec(cQuery) 
                   
                                                 
                    Else 
                        lErro      := .T.
                        Alert("Erro na compensa็ใo: Falha na execu็ใo do MaIntBxCR" )
                    EndIf 
					
				Else 
					SetOper(nSoma1,nSoma2,cA1,cA2,aNfs,aNCCs)
				EndIf 
	
			Else 
				Alert("Nenhum Tํtulo foi selecionado (painel direito)")
			EndIf	
			
			(cA2)->(DbCloseArea())
			
		Else 
			Alert("Nenhuma NCC foi selecionada (painel esquerdo)")
		EndIf 
			
		(cA1)->(DbCloseArea())
    Else 
        
		If MsgYesNo("Da็ใo -> Os Tํtulos da esquerda serใo baixados e serแ criado um novo Tํtulo, deseja continuar?", "Confirma?")
		
			cA1    := GetNextAlias()

			cQuery := " Select * "
			cQuery += " From "+ o1TempTable:GetRealName() + " TAB1 "
			cQuery += " Where OK = '"+ oMark1:Mark() +"' "

			DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cA1),.F.,.T.)

			If (cA1)->(!Eof())

				While (cA1)->(!Eof())
                    
					If BFin070((cA1)->REC)
						aAdd(aBNcc,(cA1)->REC)
					Else 
						nRErr   := (cA1)->REC
						lEst    := .T.
					EndIf 

					(cA1)->(DbSkip())
				EndDo
				
				 If lEst // caso exista algum problema, aborta opera็ใo
				 
					lErro      := .T.
					
					Alert("Erro de processamento! O processo serแ revertido")

					For nX:= 1 to Len(aBNcc)

						If !EstNcc(aBNcc[nX]) 
							Alert("Erro no estorno, favor acionar o time de TI")
							
							exit
						EndIf

					Next nX 
					
				Else
				
					cA2    := GetNextAlias()

					cQuery := " Select * "
					cQuery += " From "+ o2TempTable:GetRealName() + " TAB2 "
					cQuery += " Where OK = '"+ oMark2:Mark() +"' "

					DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cA2),.F.,.T.)

					If (cA2)->(!Eof()) // S๓ deve existir um selecionado
					
						lEst       := .F.
						
						cPrefix    := (cA2)->E1_PREFIXO
						cNum       := (cA2)->E1_NUM
						cParc      := (cA2)->E1_PARCELA
						cTipo      := (cA2)->E1_TIPO
						cEmissao   := (cA2)->E1_EMISSAO
						cVenct     := (cA2)->E1_VENCTO
						cVencRea   := (cA2)->E1_VENCREA
						nValor     := (cA2)->E1_VALOR
						cCCli      := (cA2)->E1_CLIENTE
						cLojC      := (cA2)->E1_LOJA
						cNaturez   := (cA2)->E1_NATUREZ
						cHist      := (cA2)->E1_HIST
						cXTPSAP    := (cA2)->E1_XTPSAP
						cXCODRAZ   := (cA2)->E1_XCODRAZ
						cXREFER    := (cA2)->E1_XREFER
						cXNUMATR   := (cA2)->E1_XNUMATR 

						If Inc040(nDac,cPrefix,cNum,cParc,cEmissao,cVenct,cVencRea,nValor,cCCli,cLojC,cTipo,cNaturez,cHist,cXTPSAP,cXCODRAZ,cXREFER,cXNUMATR)

                            cQuery := " UPDATE "+ o1TempTable:GetRealName()
                            cQuery += " SET OK = '',STATUS = '3' "
                            cQuery += " WHERE REC in ("

                            For nX := 1 to Len(aBNcc)

                                If nX < Len(aBNcc)
                                    cQuery += AllTrim(Str(aBNcc[nX])) + ", "
                                Else 
                                    cQuery += AllTrim(Str(aBNcc[nX]))
                                EndIf  

                            Next nX 

                            cQuery += ")"

                            TCSqlExec(cQuery)

                            TCSqlExec("UPDATE " + o2TempTable:GetRealName() + " SET OK = '',STATUS = '3' WHERE DAC = "+ AllTrim(Str((cA2)->DAC)) +" "  ) 

                            MsgAlert("Processo Da็ใo concluํdo com sucesso!","Aten็ใo")
                            cCont1 := "" // destrava browse 1
				            cCont2 := "" // destrava browse 2
                           
                        Else 

                            lErro      := .T.

                            Alert("Erro de processamento! O processo serแ revertido")
                            

                            For nX:= 1 to Len(aBNcc)

                                If EstNcc(aBNcc[nX])
                                
                                Else 
                                    Alert("Erro no estorno, favor acionar o time de TI")
                                    exit
                                EndIf

                            Next nX 

                        EndIf 

					Else 
						Alert("Nenhum Tํtulo foi selecionado (painel direito)")
					EndIf	
					
					(cA2)->(DbCloseArea())
				
				EndIf 		
				
			Else 
				Alert("Nenhuma NCC foi selecionada (painel esquerdo)")
			EndIf  
			(cA1)->(DbCloseArea())
		EndIf
	
    EndIf
	 
	
Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Canc    บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Cancela todas as opera็๕es                                 บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Canc()

    If MsgYesNo("Deseja mesmo cancelar toda a opera็ใo? (Os dados serใo apagados)", "Confirma?")

        TCSqlExec("DELETE " + o2TempTable:GetRealName() + " WHERE REC = 0 And STATUS <> '3' "  ) //deleta novo Tํtulo
        TCSqlExec("UPDATE " + o2TempTable:GetRealName() + " SET OK = '',STATUS = '' WHERE STATUS <> '3' "  ) //desmarca todo o browser 2
        TCSqlExec("UPDATE " + o1TempTable:GetRealName() + " SET OK = '',STATUS = '' WHERE STATUS <> '3' "  ) //desmarca todo o browser 1

        cCont1 := "" // destrava browse 1
        cCont2 := "" // destrava browse 2

        MsgInfo("Processo cancelado","Aten็ใo")

        oMark1:Refresh(.F.)
        oMark2:Refresh(.F.)

        oPEUp:Refresh(.F.)
        oPDUp:Refresh(.F.)
        oPDown:Refresh(.F.) 

    EndIf   

Return


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  BNcc    บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Baixa tํtulos FINA070                                      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function BFin070(nRecE1)

    Local lRet  := .F.
    Local aBaixa := {}


	Local nDescBx  := 0
	Local nJurosBx := 0
	Local cHist    := "Baixa por da็ใo F0229901"
	Local dDtBx    := dDataBase

	Private lMsErroAuto  := .F.

    Default nRecE1      := 0

    If nRecE1 > 0
        SE1->(DbGoTo(nRecE1))


        aBaixa := { {"E1_PREFIXO"  ,SE1->E1_PREFIXO         ,Nil    },;
                    {"E1_NUM"      ,SE1->E1_NUM             ,Nil    },;
                    {"E1_PARCELA"  ,SE1->E1_PARCELA         ,Nil    },;
                    {"E1_TIPO"     ,SE1->E1_TIPO            ,Nil    },;
                    {"AUTMOTBX"    ,"DAC"                   ,Nil    },;
                    {"AUTDTBAIXA"  ,dDtBx                   ,Nil    },;
                    {"AUTHIST"     ,cHist                   ,Nil    },;
                    {"AUTJUROS"    ,nJurosBx                ,Nil,.T.},;
                    {"AUTMULTA"    ,0                       ,NIL,.T.},;
                    {"AUTDESCONT"  ,nDescBx                 ,Nil,.T.},;
                    {"AUTVALREC"   ,SE1->E1_SALDO           ,Nil    } }

        MSExecAuto({|x,y| Fina070(x,y)},aBaixa,3)

        If lMsErroAuto
            Alert("Erro na baixa do Tํtulo!")
            MostraErro()
        Else
            lRet := .T.
        EndIf
    EndIf 

Return lRet


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Inc040    บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Inclui tํtulos    FINA040                                  บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Inc040(nDac,cPrefix,cNum,cParc,cEmissao,cVenct,cVencRea,nValor,cCCli,cLojC,cTipo,cNaturez,cHist,cXTPSAP,cXCODRAZ,cXREFER,cXNUMATR)

    Local lRet          := .F.
    Local aCabec        := {}
	Local aAreaSE1      := SE1->(FWGetArea())										 

    Private lMsErroAuto := .F.

    Default nDac        := 0
    Default cPrefix     := ""
    Default cNum        := ""
    Default cParc       := ""
    Default cEmissao    := ""
    Default cVenct      := ""
    Default cVencRea    := ""
    Default nValor      := 0
    Default cCCli       := ""
    Default cLojC       := ""
    Default cTipo       := ""
    Default cNaturez    := ""
    Default cHist       := ""
    Default cXTPSAP     := ""
    Default cXCODRAZ    := ""
    Default cXREFER     := ""
    Default cXNUMATR    := ""
    
    Pergunte("FIN040",.F.)

	MV_PAR01:= 2
	MV_PAR03:= 2

	// Gera Tํtulo a receber no financeiro
	aCabec := { {"E1_PREFIXO", cPrefix,             Nil},;
                {"E1_NUM"    , cNum,				Nil},;
                {"E1_TIPO"   , cTipo,				Nil},;
                {"E1_NATUREZ", cNaturez,            Nil},;
                {"E1_CLIENTE", cCCli,			    Nil},;
                {"E1_LOJA"   , cLojC,				Nil},;
                {"E1_EMISSAO", StoD(cEmissao),		Nil},;
                {"E1_VENCTO" , StoD(cVenct),		Nil},;
                {"E1_VENCREA", StoD(cVencRea),      Nil},;
                {"E1_VALOR"  , nValor,			    Nil},;             
                {"E1_HIST"   , cHist,			    Nil},;
                {"E1_XTPSAP" , cXTPSAP,			    Nil},;
                {"E1_XCODRAZ", cXCODRAZ,			Nil},;
                {"E1_XREFER" , cXNUMATR,			Nil},;
                {"E1_XNUMATR", cXNUMATR,			Nil}}

	MSExecAuto({|x,y| FINA040(x,y)}, aCabec, 3)

	If lMsErroAuto
		DisarmTransaction()
		MostraErro()
	Else
        lRet := .T.
    EndIf 

	FWRestArea(aAreaSE1)					
Return lRet

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  EstNcc    บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Estorna Baixa tํtulos FINA070                              บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function EstNcc(nRecE1)

    Local lRet  := .F.
    Local aBaixa := {}

	Local nDescBx  := 0
	Local nJurosBx := 0
	Local cHist    := "Estorno baixa por da็ใo F0229901"
	Local dDtBx    := dDataBase

	Private lMsErroAuto  := .F.

    Default nRecE1      := 0

    SE1->(DbGoTo(nRecE1))

	aBaixa := { {"E1_PREFIXO"  ,SE1->E1_PREFIXO         ,Nil    },;
		        {"E1_NUM"      ,SE1->E1_NUM             ,Nil    },;
		        {"E1_PARCELA"  ,SE1->E1_PARCELA         ,Nil    },;
		        {"E1_TIPO"     ,SE1->E1_TIPO            ,Nil    },;
		        {"AUTMOTBX"    ,"DAC"                   ,Nil    },;
		        {"AUTDTBAIXA"  ,dDtBx                   ,Nil    },;
		        {"AUTHIST"     ,cHist                   ,Nil    },;
		        {"AUTJUROS"    ,nJurosBx                ,Nil,.T.},;
		        {"AUTMULTA"    ,0                       ,NIL,.T.},;
		        {"AUTDESCONT"  ,nDescBx                 ,Nil,.T.},;
		        {"AUTVALREC"   ,SE1->E1_VALOR           ,Nil    } }

	MSExecAuto({|x,y| Fina070(x,y)},aBaixa,5)

	If lMsErroAuto
		Alert("Erro no estorno da baixa do Tํtulo por da็ใo!")
		MostraErro()
	Else
		lRet := .T.
	EndIf

Return lRet


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  fWBrow1   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Tela 1 compensa็ใo   financeira automatizada               บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function fWBrow1() 

    o1TempTable := FWTemporaryTable():New(cTab1)
    o1TempTable:SetFields( Campos() )
    o1TempTable:Create()
    
    BDados1()
    
    oMark1 := FWMarkBrowse():New()
    oMark1:SetAlias(cTab1)                
    oMark1:DisableFilter()
    oMark1:DisableConfig()
    oMark1:DisableSeek()
    oMark1:DisableSaveConfig() 
    oMark1:SetCustomMarkRec({|| Iif(Empty(cCont1), Val1(), MsgB1())})
    oMark1:SetFieldMark('OK')
    oMark1:SetTemporary(.T.)
    oMark1:AddLegend( "Empty("+ cTab1 +"->STATUS) .Or. "+ cTab1 +"->STATUS == '1' ",'GREEN',    'Tํtulo em aberto',  '1')//Legenda deve vir antes das colunas
    oMark1:AddLegend( cTab1 +"->STATUS == '2'",                                     'YELLOW',   'Tํtulo selecionado','1')
    oMark1:AddLegend( cTab1 +"->STATUS == '3'",                                     'RED',      'Tํtulo baixado',    '1')
    oMark1:SetColumns( CriaCol1() )  
    oMark1:SetOwner(oPEUp)

    oMark1:Activate()

Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  fWBrow2   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026 บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Tela 2 compensa็ใo   financeira automatizada               บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function fWBrow2() 

    o2TempTable := FWTemporaryTable():New(cTab2)
    o2TempTable:SetFields( Campos() )
    o2TempTable:Create()
    
    BDados2()
    
    oMark2 := FWMarkBrowse():New()
    oMark2:SetAlias(cTab2)                
    oMark2:DisableFilter()
    oMark2:DisableConfig()
    oMark2:DisableSeek()
    oMark2:DisableSaveConfig()
    oMark2:SetCustomMarkRec({|| Iif(Empty(cCont2), Val2(), MsgB2())})
    oMark2:SetFieldMark('OK')
    oMark2:SetTemporary(.T.)
    oMark2:AddLegend( "Empty("+ cTab2 +"->STATUS) .Or. "+ cTab2 +"->STATUS == '1' ",'GREEN',    'Tํtulo em aberto',  '1')//Legenda deve vir antes das colunas
    oMark2:AddLegend( cTab2 +"->STATUS == '2'",                                     'YELLOW',   'Tํtulo selecionado','1')
    oMark2:AddLegend( cTab2 +"->STATUS == '3'",                                     'RED',      'Tํtulo baixado',    '1')
    oMark2:SetColumns(CriaCol2())
    oMark2:SetOwner(oPDUp)

    oMark2:Activate()
    
Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Campos   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026  บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Configura็ใo de campos                                     บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Campos()

    Local aCampos := {}

    aAdd(aCampos,{"OK"          ,"C",2,0})
    aAdd(aCampos,{"STATUS"      ,"C",1,0})
    aAdd(aCampos,{"E1_PREFIXO"  ,"C",3,0})
    aAdd(aCampos,{"E1_NUM"      ,"C",9,0})
    aAdd(aCampos,{"E1_PARCELA"  ,"C",2,0})
    aAdd(aCampos,{"E1_XNUMATR"  ,"C",20,0})
    aAdd(aCampos,{"E1_XREFER"   ,"C",20,0})
    aAdd(aCampos,{"E1_XCODRAZ"  ,"C",1,0})
    aAdd(aCampos,{"E1_XTPSAP"   ,"C",3,0})
    aAdd(aCampos,{"E1_HIST"     ,"C",80,0})
    aAdd(aCampos,{"E1_NATUREZ"  ,"C",10,0})
    aAdd(aCampos,{"E1_CLIENTE"  ,"C",TamSx3("A1_COD")[1],0})
    aAdd(aCampos,{"E1_LOJA"     ,"C",TamSx3("A1_LOJA")[1],0})
    aAdd(aCampos,{"E1_TIPO"     ,"C",3,0})
    aAdd(aCampos,{"E1_EMISSAO"  ,"D",8,0})
    aAdd(aCampos,{"E1_VENCTO"   ,"D",8,0})
    aAdd(aCampos,{"E1_VENCREA"  ,"D",8,0})
    aAdd(aCampos,{"E1_VALOR"    ,"N",16,2})
    aAdd(aCampos,{"E1_SALDO"    ,"N",16,2})
    aAdd(aCampos,{"REC"         ,"N",17,0})
    aAdd(aCampos,{"VCOMP"       ,"N",16,2})
    aAdd(aCampos,{"DAC"         ,"N",17,0})

Return aCampos 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  CriaCol1 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026  บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Configura็ใo de campos para apresentar na tela             บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function CriaCol1()

    Local nAtual       := 0 
    Local aColunas := {}
    Local aCpoBro  := {}
    Local oColumn
     
    //Adicionando campos que serใo mostrados na tela
    //[1] - Campo da Temporaria
    //[2] - Titulo
    //[3] - Tipo
    //[4] - Tamanho
    //[5] - Decimais
    //[6] - Mรกscara


        aCpoBro	:= {    { "E1_PREFIXO"	, "Prefixo"     ,"C",3,0,"@!"},;			
				        { "E1_NUM"		, "Numero"      ,"C",9,0,"@!"},;
                        { "E1_PARCELA"	, "Parcela"     ,"C",2,0,"@!"},;
                        { "E1_XNUMATR"	, "Num atrib"   ,"C",20,0,"@!"},;
                        { "E1_XREFER"	, "Referencia"  ,"C",20,0,"@!"},;
                        { "E1_CLIENTE"	, "Cliente"     ,"C",TamSx3("A1_COD")[1],0,"@!"},;
                        { "E1_TIPO"	    , "Tipo"        ,"C",3,0,"@!"},;			
				        { "E1_EMISSAO"	, "Emissao"     ,"D",8,0,""},;			
				        { "E1_VENCTO"	, "Vencimento"  ,"D",8,0,""},;			
				        { "E1_VENCREA"	, "Venc Real"   ,"D",8,0,""},;	
                        { "E1_VALOR"	, "Valor"       ,"N",16,2,"@E 9,999,999,999,999.99"},;	
                        { "E1_SALDO"	, "Saldo"       ,"N",16,2,"@E 9,999,999,999,999.99"}}
 
    //Percorrendo todos os campos da estrutura
    For nAtual := 1 To Len(aCpoBro)
        //Cria a coluna
        oColumn := FWBrwColumn():New()
        oColumn:SetData(&('{|| ' + (cTab1) + '->' + aCpoBro[nAtual][1] +'}'))
        oColumn:SetTitle(aCpoBro[nAtual][2])
        oColumn:SetType(aCpoBro[nAtual][3])
        oColumn:SetSize(aCpoBro[nAtual][4])
        oColumn:SetDecimal(aCpoBro[nAtual][5])
        oColumn:SetPicture(aCpoBro[nAtual][6])
 
        //Adiciona a coluna
        aAdd(aColunas, oColumn)
    Next

Return aColunas

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  CriaCol2 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026  บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Configura็ใo de campos para apresentar na tela             บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function CriaCol2()

    Local nAtual       := 0 
    Local aColunas := {}
    Local aCpoBro  := {}
    Local oColumn
     
    //Adicionando campos que serใo mostrados na tela
    //[1] - Campo da Temporaria
    //[2] - Titulo
    //[3] - Tipo
    //[4] - Tamanho
    //[5] - Decimais
    //[6] - Mรกscara


        aCpoBro	:= {    { "E1_PREFIXO"	, "Prefixo"     ,"C",3,0,"@!"},;			
				        { "E1_NUM"		, "Numero"      ,"C",9,0,"@!"},;
                        { "E1_PARCELA"	, "Parcela"     ,"C",2,0,"@!"},;
                        { "E1_XNUMATR"	, "Num atrib"   ,"C",20,0,"@!"},;
                        { "E1_XREFER"	, "Referencia"  ,"C",20,0,"@!"},;
                        { "E1_CLIENTE"	, "Cliente"     ,"C",TamSx3("A1_COD")[1],0,"@!"},;
                        { "E1_TIPO"	    , "Tipo"        ,"C",3,0,"@!"},;			
				        { "E1_EMISSAO"	, "Emissao"     ,"D",8,0,""},;			
				        { "E1_VENCTO"	, "Vencimento"  ,"D",8,0,""},;			
				        { "E1_VENCREA"	, "Venc Real"   ,"D",8,0,""},;	
                        { "E1_VALOR"	, "Valor"       ,"N",16,2,"@E 9,999,999,999,999.99"},;	
                        { "E1_SALDO"	, "Saldo"       ,"N",16,2,"@E 9,999,999,999,999.99"}}
 
    //Percorrendo todos os campos da estrutura
    For nAtual := 1 To Len(aCpoBro)
        //Cria a coluna
        oColumn := FWBrwColumn():New()
        oColumn:SetData(&('{|| ' + (cTab2) + '->' + aCpoBro[nAtual][1] +'}'))
        oColumn:SetTitle(aCpoBro[nAtual][2])
        oColumn:SetType(aCpoBro[nAtual][3])
        oColumn:SetSize(aCpoBro[nAtual][4])
        oColumn:SetDecimal(aCpoBro[nAtual][5])
        oColumn:SetPicture(aCpoBro[nAtual][6])
 
        //Adiciona a coluna
        aAdd(aColunas, oColumn)
    Next

Return aColunas

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  BDados1 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Busca os titulos NCC conforme parametros iniciais          บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function BDados1()
//FINA330
    Local cQuery    := ""
    Local cTabA   := GetNextAlias()

    cQuery := " Select E1_PREFIXO,E1_NUM,E1_PARCELA,E1_EMISSAO,E1_VENCTO,E1_VENCREA,E1_VALOR,E1_SALDO,R_E_C_N_O_ as REC,E1_TIPO,E1_CLIENTE,E1_LOJA,E1_XNUMATR,E1_XREFER,E1_XCODRAZ,E1_XTPSAP,E1_NATUREZ,E1_HIST "
    cQuery += " From " + RetSqlName("SE1") + " SE1 "  
    cQuery += " Where SE1.D_E_L_E_T_ = ' ' "  
    cQuery += " And E1_TIPO = 'NCC' "
    cQuery += " And E1_NUMBOR = ' ' "
    cQuery += " And E1_SALDO > 0 "
    cQuery += " And E1_CLIENTE = '"+ MV_PAR01 +"' "
    cQuery += " And E1_LOJA = '"+ MV_PAR02 +"' "
    cQuery += " And E1_EMISSAO between '"+ DtoS(MV_PAR05) +"' and '"+ DtoS(MV_PAR06) +"' "
    cQuery += " And E1_VENCREA between '"+ DtoS(MV_PAR07) +"' and '"+ DtoS(MV_PAR08) +"' "
	
	If MV_PAR09 = 1
		cQuery += " Order By E1_VALOR,E1_VENCREA,E1_PREFIXO,E1_NUM,E1_PARCELA "
	Else
		cQuery += " Order By E1_VENCREA,E1_PREFIXO,E1_NUM,E1_PARCELA "
	EndIf 
	
    DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cTabA),.F.,.T.)

    While (cTabA)->(!Eof())

        RecLock(cTab1,.T.)   

            (cTab1)->OK         :=  Space(2)
            (cTab1)->E1_PREFIXO := (cTabA)->E1_PREFIXO
            (cTab1)->E1_NUM     := (cTabA)->E1_NUM
            (cTab1)->E1_PARCELA := (cTabA)->E1_PARCELA
            (cTab1)->E1_CLIENTE := (cTabA)->E1_CLIENTE
            (cTab1)->E1_LOJA    := (cTabA)->E1_LOJA
            (cTab1)->E1_XNUMATR := (cTabA)->E1_XNUMATR
            (cTab1)->E1_XREFER  := (cTabA)->E1_XREFER 
            (cTab1)->E1_XCODRAZ := (cTabA)->E1_XCODRAZ
            (cTab1)->E1_XTPSAP  := (cTabA)->E1_XTPSAP
            (cTab1)->E1_HIST    := (cTabA)->E1_HIST 
            (cTab1)->E1_NATUREZ := (cTabA)->E1_NATUREZ
            (cTab1)->E1_TIPO    := (cTabA)->E1_TIPO  
            (cTab1)->E1_EMISSAO := StoD((cTabA)->E1_EMISSAO )
            (cTab1)->E1_VENCTO  := StoD((cTabA)->E1_VENCTO )
            (cTab1)->E1_VENCREA := StoD((cTabA)->E1_VENCREA )
            (cTab1)->E1_VALOR   := (cTabA)->E1_VALOR
            (cTab1)->E1_SALDO   := (cTabA)->E1_SALDO
            (cTab1)->REC        := (cTabA)->REC

        (cTab1)->(MsUnLock())

        (cTabA)->(DbSkip())
    EndDo
  
    (cTabA)->(DbCloseArea())
    (cTab1)->(DbGoTop())

Return

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  BDados2 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Busca os titulos NF conforme parametros iniciais          บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function BDados2()
 
    Local cQuery    := ""
    Local cTabB   := GetNextAlias()

    cQuery := " Select E1_PREFIXO,E1_NUM,E1_PARCELA,E1_EMISSAO,E1_VENCTO,E1_VENCREA,E1_VALOR,E1_SALDO,R_E_C_N_O_ as REC,E1_TIPO,E1_CLIENTE,E1_LOJA,E1_XNUMATR,E1_XREFER,E1_XCODRAZ,E1_XTPSAP,E1_NATUREZ,E1_HIST "
    cQuery += " From " + RetSqlName("SE1") + " SE1 "  
    cQuery += " Where SE1.D_E_L_E_T_ = ' ' "  
    cQuery += " And E1_TIPO <> 'NCC' "
    cQuery += " And (E1_XCODRAZ = 'F' or E1_TIPO = 'NF') "
    cQuery += " And E1_NUMBOR = ' ' "
    cQuery += " And E1_SALDO > 0 "
    cQuery += " And E1_CLIENTE = '"+ cComCli +"' "
    cQuery += " And E1_LOJA = '"+ cComLoj +"' "

    If MV_PAR09 = 1
		cQuery += " Order By E1_VALOR,E1_VENCREA,E1_PREFIXO,E1_NUM,E1_PARCELA "
	Else
		cQuery += " Order By E1_VENCREA,E1_PREFIXO,E1_NUM,E1_PARCELA "
	EndIf 

    DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cTabB),.F.,.T.)

    While (cTabB)->(!Eof())

        RecLock(cTab2,.T.)   

            (cTab2)->OK         :=  Space(2)
            (cTab2)->E1_PREFIXO := (cTabB)->E1_PREFIXO
            (cTab2)->E1_NUM     := (cTabB)->E1_NUM
            (cTab2)->E1_PARCELA := (cTabB)->E1_PARCELA
            (cTab2)->E1_CLIENTE := (cTabB)->E1_CLIENTE
            (cTab2)->E1_LOJA    := (cTabB)->E1_LOJA
            (cTab2)->E1_XNUMATR := (cTabB)->E1_XNUMATR
            (cTab2)->E1_XREFER  := (cTabB)->E1_XREFER 
            (cTab2)->E1_XCODRAZ := (cTabB)->E1_XCODRAZ
            (cTab2)->E1_XTPSAP  := (cTabB)->E1_XTPSAP
            (cTab2)->E1_HIST    := (cTabB)->E1_HIST 
            (cTab2)->E1_NATUREZ := (cTabB)->E1_NATUREZ
            (cTab2)->E1_TIPO    := (cTabB)->E1_TIPO  
            (cTab2)->E1_EMISSAO := StoD((cTabB)->E1_EMISSAO )
            (cTab2)->E1_VENCTO  := StoD((cTabB)->E1_VENCTO )
            (cTab2)->E1_VENCREA := StoD((cTabB)->E1_VENCREA )
            (cTab2)->E1_VALOR   := (cTabB)->E1_VALOR
            (cTab2)->E1_SALDO   := (cTabB)->E1_SALDO
            (cTab2)->REC        := (cTabB)->REC

        (cTab2)->(MsUnLock())

        (cTabB)->(DbSkip())
    EndDo
  
    (cTabB)->(DbCloseArea())
    (cTab2)->(DbGoTop())
   
Return

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  GetNum บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026   บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Busca pr๓ximo numero                                       บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function GetNum(cPrefixo,cNum, cTipo)

	Local cTabD     
	Local cQuery    := ''

	Default cPrefixo:= ''
    Default cNum    := ''
	Default cTipo   := ''

    DbSelectArea("SE1")
	SE1->(DbSetOrder(1))
    
    If Empty(cNum)

        cTabD     := GetNextAlias()

	    cNum := StrZero(1, TamSX3("E1_NUM")[1]) 

        cQuery := " Select E1_NUM"						
        cQuery += " From " + RetSqlName("SE1") + " SE1 "				
        cQuery += " Where D_E_L_E_T_ = ' ' "  	
        cQuery += "	And E1_PREFIXO = '"+ cPrefixo +"' " 					
        cQuery += "	And E1_TIPO    = '"+ cTipo +"' " 					
        cQuery += "	And E1_FILIAL  = '" + xFilial("SE1") + "' "
        cQuery += " And ROWNUM = 1 "
        cQuery += "	Order By E1_NUM desc " 

        DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cTabD),.F.,.T.)

        If (cTabD)->(!Eof())
    
            cNum := Soma1((cTabD)->E1_NUM)

            While SE1->(DbSeek(xFilial("SE1") + PadR(cPrefixo,TamSX3("E1_PREFIXO")[1]) + cNum ))
                cNum := Soma1(cNum)
            EndDo

        Else 
            cNum := "000000001"    
        EndIf

        (cTabD)->(DbCloseArea())
    Else 
        While SE1->(DbSeek(xFilial("SE1") + PadR(cPrefixo,TamSX3("E1_PREFIXO")[1]) + cNum ))
            cNum := Soma1(cNum)
        EndDo
    EndIf 

Return cNum

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Val1 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026      บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Valida Sele็ใo browser 1                                   บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Val1()

    Local lRet := .F.

    If (cTab1)->STATUS <> "2" .And. (cTab1)->STATUS <> "3"
        lRet := .T.

        If ( !oMark1:IsMark() )
            RecLock(cTab1,.F.)
            (cTab1)->OK := oMark1:Mark()
            (cTab1)->(MsUnLock())
        Else
            RecLock(cTab1,.F.)
                (cTab1)->OK  := ""
            (cTab1)->(MsUnLock())
        EndIf
        oMark1:Refresh(.F.)      
    Else 
        Alert("Este registro jแ foi processado")
    EndIf 

Return lRet

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Val2 บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026      บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Valida Sele็ใo browser 2                                   บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Val2()

    Local lRet := .T.
 
    If (cTab2)->STATUS <> "2" .And. (cTab2)->STATUS <> "3"

        lRet := .T.

        If ( !oMark2:IsMark() )
            RecLock(cTab2,.F.)
            (cTab2)->OK := oMark2:Mark()
            (cTab2)->(MsUnLock())
        Else
            RecLock(cTab2,.F.)
                (cTab2)->OK  := ""
            (cTab2)->(MsUnLock())
        EndIf
        oMark2:Refresh(.F.)
    Else 
        Alert("Este registro jแ foi processado")    
    EndIf 

Return lRet

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  MsgB1บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026      บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Mensagem de bloqueio do browse 1                           บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function MsgB1()
    Alert("Aten็ใo! Registros bloqueados! Para desbloquear, confirme as opera็๕es ou cancele a sele็ใo")
Return .F.

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  MsgB1บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026      บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Mensagem de bloqueio do browse 1                           บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function MsgB2()
    Alert("Aten็ใo! Registros bloqueados! Para desbloquear, confirme as opera็๕es ou cancele a sele็ใo")
Return .F.

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  SetOper Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026     บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Selecione a opera็ใo                                       บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function SetOper(nSoma1,nSoma2,cA1,cA2,aNfs,aNCCs)
	
	Local lOk       := .T.
    Local lErro     := .F.

    Local aPergs    := {}
    Local nTipo     := 0

    Local cQuery    := ""
    Local nX        := 0
	
	Local cNome1    := Posicione("SA1",1,xFilial("SA1") + PadR(cCli1,TamSX3("A1_COD")[1]) + cLCli1, "A1_NREDUZ" )
	Local cNome2    := Posicione("SA1",1,xFilial("SA1") + PadR(cComCli,TamSX3("A1_COD")[1]) + cComLoj, "A1_NREDUZ" )

    Default nSoma1  := 0
    Default nSoma2  := 0
    Default cA1     := ""
    Default cA2     := ""
    Default aNfs    := {}
    Default aNCCs   := {}
	
    aAdd(aPergs, {2, "Tipo processo",nTipo, {"1=Saldo para o cliente "+ cCli1 + " - " + AllTrim(cNome1) ,"2=Saldo para o cliente "+ cComCli + " - " + AllTrim(cNome2)},     122, ".T.", .F.})
 
    If ParamBox(aPergs, "Selecione a opera็ใo desejada")

        nTipo := MV_PAR01

		If nTipo = "1"

            If nSoma1 > nSoma2
                //Selecione o Tํtulo que irแ manter o saldo
                SltTit(nSoma1,nSoma2,cA1,cA2)
            Else 
                
                If MsgYesNo("Este processo irแ baixar todos os tํtulos da esquerda, baixar todos os da direita, e irแ criar um novo tํtulo para o cliente da esquerda","Aten็ใo")
                    SCD1(cA1,cA2,nSoma1 - nSoma2)
                Else 
                    lOk    := .F.
                EndIf

            EndIf 
			
		ElseIf nTipo = "2" 
			//Baixar todos as Nccs, Baixar a NF e criar novo Tํtulo

            If nSoma1 < nSoma2
            
                Pergunte("FIN330",.T.)
                    
                If MaIntBxCR(3, aNfs, , aNCCs, , {.T., .F., .F., .F., .F., .F.}, , , , , nSoma1, , , , 1, {})

                    cQuery := " UPDATE "+ o1TempTable:GetRealName()
                    cQuery += " SET OK = '',STATUS = '3' "
                    cQuery += " WHERE REC in ("

                    For nX := 1 to Len(aNCCs)

                        If nX < Len(aNCCs)
                            cQuery += AllTrim(Str(aNCCs[nX])) + ", "
                        Else 
                            cQuery += AllTrim(Str(aNCCs[nX]))
                        EndIf  

                    Next nX 

                    cQuery += ")"

                    TCSqlExec(cQuery)

                    cQuery := " UPDATE "+ o2TempTable:GetRealName()
                    cQuery += " SET OK = '',STATUS = '3' "
                    cQuery += " WHERE REC in ("

                    For nX := 1 to Len(aNfs)

                        If nX < Len(aNfs)
                            cQuery += AllTrim(Str(aNfs[nX])) + ", "
                        Else 
                            cQuery += AllTrim(Str(aNfs[nX]))
                        EndIf  

                    Next nX 

                    cQuery += ")"

                    TCSqlExec(cQuery) 
                                                   
                Else 
                    lErro      := .T.
                    Alert("Erro na compensa็ใo: Falha na execu็ใo do MaIntBxCR" )
                EndIf 
            Else 
                If MsgYesNo("Este processo irแ baixar todos os tํtulos da direita, baixar todos os da esquerda, e irแ criar um novo tํtulo para o cliente da direita","Aten็ใo")
                    SCD2(cA1,cA2,nSoma1 - nSoma2)
                Else 
                    lOk    := .F.
                EndIf
            EndIf 

		Else 
			lOk    := .F.
			Alert("Nenhuma opera็ใo selecionada")
		EndIf 
		
    EndIf

Return lOk

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  SltTit  Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026     บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Sele็ใo de tํtulos                                         บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function SltTit(nSoma1,nSoma2,cA1,cA2)
	
	Local cAlias
	Local cQuery	:= ""

    Local aColunas  := {}
    Local oColumn
    Local aCpoBro   := {}
    Local nAtual    := 0

    Local nSaldo    := 0

    Local oBt1
    Local oBt2

    Private o3TempTable
	Private oMark3
	Private cTab3
    Private oDlg2

    Default nSoma1 := 0
    Default nSoma2 := 0

    If nSoma1 > nSoma2
       nSaldo:=  nSoma1 - nSoma2
    Else 
       nSaldo:=  nSoma2 - nSoma1
    EndIf 

	o3TempTable := FWTemporaryTable():New(cTab3)
		
	o3TempTable:SetFields( Campos() )
	o3TempTable:Create()
	
	cAlias    := GetNextAlias()

	cQuery := " Select * "
	cQuery += " From "+ o1TempTable:GetRealName() + " TAB1 "
	cQuery += " Where OK = '"+ oMark1:Mark() +"' "

	DbUseArea(.T., 'TOPCONN', TcGenQry(,,cQuery),(cAlias),.F.,.T.)

	While (cAlias)->(!Eof())

         RecLock(cTab3,.T.)   

            (cTab3)->OK         :=  Space(2)
            (cTab3)->E1_PREFIXO := (cAlias)->E1_PREFIXO
            (cTab3)->E1_NUM     := (cAlias)->E1_NUM
            (cTab3)->E1_PARCELA := (cAlias)->E1_PARCELA
            (cTab3)->E1_CLIENTE := (cAlias)->E1_CLIENTE
            (cTab3)->E1_LOJA    := (cAlias)->E1_LOJA
            (cTab3)->E1_XNUMATR := (cAlias)->E1_XNUMATR
            (cTab3)->E1_XREFER  := (cAlias)->E1_XREFER 
            (cTab3)->E1_XCODRAZ := (cAlias)->E1_XCODRAZ
            (cTab3)->E1_XTPSAP  := (cAlias)->E1_XTPSAP
            (cTab3)->E1_HIST    := (cAlias)->E1_HIST 
            (cTab3)->E1_NATUREZ := (cAlias)->E1_NATUREZ
            (cTab3)->E1_TIPO    := (cAlias)->E1_TIPO  
            (cTab3)->E1_EMISSAO := StoD((cAlias)->E1_EMISSAO )
            (cTab3)->E1_VENCTO  := StoD((cAlias)->E1_VENCTO )
            (cTab3)->E1_VENCREA := StoD((cAlias)->E1_VENCREA )
            (cTab3)->E1_VALOR   := (cAlias)->E1_VALOR
            (cTab3)->E1_SALDO   := (cAlias)->E1_SALDO
            (cTab3)->REC        := (cAlias)->REC

        (cTab3)->(MsUnLock())
		

		(cAlias)->(DbSkip())
	EndDo
		
	
	(cAlias)->(DbCloseArea())

     aCpoBro	:= {    { "E1_PREFIXO"	, "Prefixo"     ,"C",3,0,"@!"},;			
				        { "E1_NUM"		, "Numero"      ,"C",9,0,"@!"},;
                        { "E1_PARCELA"	, "Parcela"     ,"C",2,0,"@!"},;
                        { "E1_XNUMATR"	, "Num atrib"   ,"C",20,0,"@!"},;
                        { "E1_XREFER"	, "Referencia"  ,"C",20,0,"@!"},;
                        { "E1_CLIENTE"	, "Cliente"     ,"C",TamSx3("A1_COD")[1],0,"@!"},;
                        { "E1_TIPO"	    , "Tipo"        ,"C",3,0,"@!"},;			
				        { "E1_EMISSAO"	, "Emissao"     ,"D",8,0,""},;			
				        { "E1_VENCTO"	, "Vencimento"  ,"D",8,0,""},;			
				        { "E1_VENCREA"	, "Venc Real"   ,"D",8,0,""},;	
                        { "E1_VALOR"	, "Valor"       ,"N",16,2,"@E 9,999,999,999,999.99"},;	
                        { "E1_SALDO"	, "Saldo"       ,"N",16,2,"@E 9,999,999,999,999.99"}}
 
    //Percorrendo todos os campos da estrutura
    For nAtual := 1 To Len(aCpoBro)
        //Cria a coluna
        oColumn := FWBrwColumn():New()
        oColumn:SetData(&('{|| ' + (cTab3) + '->' + aCpoBro[nAtual][1] +'}'))
        oColumn:SetTitle(aCpoBro[nAtual][2])
        oColumn:SetType(aCpoBro[nAtual][3])
        oColumn:SetSize(aCpoBro[nAtual][4])
        oColumn:SetDecimal(aCpoBro[nAtual][5])
        oColumn:SetPicture(aCpoBro[nAtual][6])
 
        //Adiciona a coluna
        aAdd(aColunas, oColumn)
    Next
	

	DEFINE MSDIALOG oDlg2 TITLE "Selecione o tํtulo que irแ ter saldo" FROM 000, 000  TO 1000, 2000 COLORS 0, 16777215 PIXEL
        
			oMark3 := FWMarkBrowse():New()
			oMark3:SetAlias(cTab3)                
			oMark3:DisableFilter()
			oMark3:DisableConfig()
			oMark3:DisableSeek()
			oMark3:DisableSaveConfig() 
			oMark3:SetCustomMarkRec({|| Val3(nSaldo) })
			oMark3:SetFieldMark('OK')
			oMark3:SetTemporary(.T.)
			oMark3:SetColumns( aColunas() )  
			
		oMark3:Activate()


        @ 005, 060 BUTTON oBt1 PROMPT "Confirmar" SIZE 045, 015 OF oDlg2 PIXEL  ACTION ConfB((cTab3)->REC,cA1,cA2)  
        @ 005, 219 BUTTON oBt2 PROMPT "Cancelar" SIZE 045, 015 OF oDlg2 PIXEL ACTION oDlg2:End()


    ACTIVATE MSDIALOG oDlg2 CENTERED 


    o3TempTable:Delete()

    cTab3       := ""

	FwFreeObj( oMark3 )
    FwFreeObj( o3TempTable )
    FwFreeObj( oDlg2 )
    
	
Return 

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  ConfB  บ Autor:Eduardo Bego Mantoan  บ Data ณ  14/12/2025    บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Confirma sele็ใo de tํtulo e executa processo              บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function ConfB(nRec,cA1,cA2)

    Local lOk   := .T.

    Local nSoma := 0
    Local nSoma2:= 0

    Local aNccs := {}
    Local aNfs  := {}

    Local nX    := 0

    Local cQuery:= ""

    Default nRec := 0 

    If nRec > 0

        (cA1)->(DbGoTop())
        (cA2)->(DbGoTop())

        While (cA1)->(!Eof())

            If  (cA1)->REC <> nRec
                aAdd(aNccs,(cA1)->REC)

                nSoma += (cA1)->E1_SALDO
            Else 
                nSoma2 := (cA1)->E1_SALDO
            EndIf

            (cA1)->(DbSkip())
        EndDo  

        While (cA2)->(!Eof())

            aAdd(aNfs,(cA2)->REC)

            (cA2)->(DbSkip())
        EndDo 

        (cA1)->(DbGoTop())
        (cA2)->(DbGoTop())

        If Len(aNccs) > 0 .And. Len(aNfs) > 0 

            Pergunte("FIN330",.T.)
                    
            If MaIntBxCR(3, aNfs, , aNCCs, , {.T., .F., .F., .F., .F., .F.}, , , , , nSoma, , , , 1, {})

                cQuery := " UPDATE "+ o1TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aNCCs)

                    If nX < Len(aNCCs)
                        cQuery += AllTrim(Str(aNCCs[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aNCCs[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery)

                cQuery := " UPDATE "+ o2TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aNfs)

                    If nX < Len(aNfs)
                        cQuery += AllTrim(Str(aNfs[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aNfs[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery) 

                If MaIntBxCR(3, aNfs, , {nRec}, , {.T., .F., .F., .F., .F., .F.}, , , , , nSoma, , , , 1, {})

                    cQuery := " UPDATE "+ o1TempTable:GetRealName()
                    cQuery += " SET OK = '',STATUS = '3' "
                    cQuery += " WHERE REC = "+ AllTrim(Str(nRec)) +"  "

                    TCSqlExec(cQuery) 
                Else 
                    lOk      := .F.
                    Alert("Erro na compensa็ใo: Falha na execu็ใo do MaIntBxCR" )      
                EndIf 
                                           
            Else 
                lOk      := .F.
                Alert("Erro na compensa็ใo: Falha na execu็ใo do MaIntBxCR" )
            EndIf 
        Else 
            lOk      := .F.
            Alert("Registros nใo encontrados, processo abortado")
        EndIf 


    Else 
         lOk   := .F.
        Alert("Nenhum tํtulo selecionado") 
    EndIf 

    oDlg2:End()

Return lOk

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  Val3  บ Autor:Eduardo Bego Mantoan  บ Data ณ  14/12/2025     บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Valida sele็ใo no browser 3                                บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function Val3(nSaldo)

    Local lRet := .T.

    Default nSaldo := 0
    
    If nSaldo <= (cTab3)->E1_SALDO

        TCSqlExec("UPDATE " + o3TempTable:GetRealName() + " SET OK = '' WHERE R_E_C_N_O_ != " + cValToChar((cTab3)->(RecNo()))) 
        
        lRet := .T.

        If ( !oMark3:IsMark() )
            RecLock(cTab3,.F.)
            (cTab3)->OK := oMark3:Mark()
            (cTab3)->(MsUnLock())
        Else
            RecLock(cTab3,.F.)
                (cTab3)->OK  := ""
            (cTab3)->(MsUnLock())
        EndIf
        oMark3:Refresh(.F.)
    Else 

        TCSqlExec("UPDATE " + o3TempTable:GetRealName() + " SET OK = '' WHERE R_E_C_N_O_ = " + cValToChar((cTab3)->(RecNo()))) 

        Alert("Saldo restante ้ maior que o saldo do tํtulo, registro nใo poderแ ser selecionado")
        lRet := .F.

    EndIf  

Return lRet




/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  SCD1   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026     บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Baixa todos os titulos e cria um novo para o cliente1      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function SCD1(cA1,cA2,nSaldo) 

    Local lRet      := .T.
    Local lErro     := .F.

    Local aBNcc     := {}
    Local aBNF      := {}

    Local cPrefix   := Space(3)
    Local cNumero   := Space(9)
    Local cTipo     := Space(3)
    Local cNaturez  := Space(10)
    Local cXNUMATR  := Space(20)
    Local cXREFER   := Space(20)
    Local cXCODRAZ  := Space(1)
    Local cXTPSAP   := Space(3)
    Local cHist     := Space(80)

    Local cEPrefix    := ""
    Local cENum       := ""
    Local cETipo      := ""
    Local cENaturz    := ""
    Local cEATR       := ""
    Local cERefer     := ""
    Local cECodRaz    := ""
    Local cESAP       := ""
    Local cEHist      := ""

    Local cVenc     := ""

    Local aPergs2   := {}

    Local cQuery    := ""

    Local nX        := 0

    Default nSaldo  := 0

    If nSaldo <> 0

        If nSaldo < 0
            nSaldo  := nSaldo * -1 
        EndIf 

        aAdd(aPergs2, {1, "Prefixo",        cPrefix,    "",".T.","",".T."   , 80,.T.})
        aAdd(aPergs2, {1, "Numero",         cNumero,    "",".T.","",".T."   , 80,.T.})
        aAdd(aPergs2, {1, "Tipo",           cTipo,      "",".T.","05",".T." , 80,.T.})
        aAdd(aPergs2, {1, "Natureza",       cNaturez,    "",".T.","SED",".T.", 80,.T.}) 
        aAdd(aPergs2, {1, "Num atrib",      cXNUMATR,    "",".T.","",".T."   , 80,.T.})
        aAdd(aPergs2, {1, "Referencia",     cXREFER,    "",".T.","",".T."   , 80,.T.})
        aAdd(aPergs2, {1, "Razใo Esp.",     cXCODRAZ,   "",".T.","ZZU",".T.", 80,.T.})
        aAdd(aPergs2, {1, "Tip Doc CAOA",   cXTPSAP,    "",".T.","ZE8",".T.", 80,.T.})
        aAdd(aPergs2, {1, "Historico",      cHist,      "",".T.","",".T."   , 80,.T.})

        //Se a pergunta for confirma, chama a tela
        If ParamBox(aPergs2, "Cliente: "+ (cA1)->E1_CLIENTE +" Valor: "+ Alltrim(Str(nSaldo)))

            cNumero := GetNum(MV_PAR01,MV_PAR02, MV_PAR03)

                cEPrefix    := MV_PAR01
                cENum       := MV_PAR02
                cETipo      := MV_PAR03
                cENaturz    := MV_PAR04
                cEATR       := MV_PAR05
                cERefer     := MV_PAR06
                cECodRaz    := MV_PAR07
                cESAP       := MV_PAR08
                cEHist      := MV_PAR09

            nDac ++

            cVenc := DtoS(DataValida(Date(),.T.))

            RecLock(cTab1,.T.)  

                (cTab1)->OK         :=  oMark2:Mark()
                (cTab1)->E1_PREFIXO := MV_PAR01
                (cTab1)->E1_NUM     := cNumero
                (cTab1)->E1_XNUMATR := MV_PAR05
                (cTab1)->E1_XREFER  := MV_PAR06
                (cTab1)->E1_XCODRAZ := MV_PAR07
                (cTab1)->E1_XTPSAP  := MV_PAR08
                (cTab1)->E1_HIST    := AllTrim(MV_PAR09)
                (cTab1)->E1_TIPO    := MV_PAR03
                (cTab1)->E1_NATUREZ := MV_PAR04
                (cTab1)->E1_PARCELA := ""
                (cTab1)->E1_CLIENTE := cCli1  
                (cTab1)->E1_LOJA    := cLCli1 
                (cTab1)->E1_EMISSAO := Date()
                (cTab1)->E1_VENCTO  := StoD(cVenc)
                (cTab1)->E1_VENCREA := StoD(cVenc)
                (cTab1)->E1_VALOR   := nSaldo
                (cTab1)->E1_SALDO   := nSaldo
                (cTab1)->REC        := 0
                (cTab1)->DAC        := nDac

            (cTab1)->(MsUnLock())

            (cA1)->(DbGoTop())

            While  (cA1)->(!Eof())

                BFin070((cA1)->REC)
                aAdd(aBNcc,(cA1)->REC)

                (cA1)->(DbSkip())
            EndDo

            (cA2)->(DbGoTop())
            
            While  (cA2)->(!Eof())

                BFin070((cA2)->REC)
                aAdd(aBNF,(cA2)->REC)

                (cA2)->(DbSkip())
            EndDo

            If Inc040(nDac,cEPrefix,cNumero,"",DtoS(Date()),cVenc,cVenc,nSaldo,cCli1,cLCli1,cETipo,cENaturz,cEHist,cESAP,cECodRaz,cERefer,cEATR)

                cQuery := " UPDATE "+ o1TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aBNcc)

                    If nX < Len(aBNcc)
                        cQuery += AllTrim(Str(aBNcc[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aBNcc[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery)
                
                cQuery := " UPDATE "+ o2TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aBNF)

                    If nX < Len(aBNF)
                        cQuery += AllTrim(Str(aBNF[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aBNF[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery)

                TCSqlExec("UPDATE " + o1TempTable:GetRealName() + " SET OK = '',STATUS = '3' WHERE DAC = "+ AllTrim(Str(nDac)) +" "  ) 
                
                MsgAlert("Processo concluํdo com sucesso","Aten็ใo")

            Else 

                lErro      := .T.

                Alert("Erro de processamento! O processo serแ revertido")

                For nX:= 1 to Len(aBNcc)

                    If EstNcc(aBNcc[nX])
                    
                    Else 
                        Alert("Erro no estorno, favor acionar o time de TI")
                        exit
                    EndIf

                Next nX 

            EndIf 
        EndIf 

    Else
        lRet := .F.
        Alert("Saldo zero, processo abortado")
    EndIf 

    oMark1:Refresh(.T.)
    oMark2:Refresh(.T.)

Return lRet


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
ฑฑษออออออออออัออออออออออหอออออออัออออออออออออออออออออหออออออัอออออออออออออปฑฑ
ฑฑบPrograma  SCD2   บ Autor:Eduardo Bego Mantoan  บ Data ณ  19/01/2026     บฑฑ
ฑฑฬออออออออออุออออออออออสอออออออฯออออออออออออออออออออสออออออฯอออออออออออออนฑฑ
ฑฑบDesc.     ณ Baixa todos os titulos e cria um novo para o cliente2      บฑฑ
ฑฑบ          ณ Financeiro                           					  บฑฑ
ฑฑฬออออออออออุออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออนฑฑ
ฑฑบUso       ณCAOA                                                        บฑฑ
ฑฑศออออออออออฯออออออออออออออออออออออออออออออออออออออออออออออออออออออออออออผฑฑ
ฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑฑ
฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿฿
*/
Static Function SCD2(cA1,cA2,nSaldo) 

    Local lRet      := .T.
    Local lErro     := .F.

    Local aBNcc     := {}
    Local aBNF      := {}

    Local cPrefix   := Space(3)
    Local cNumero   := Space(9)
    Local cTipo     := Space(3)
    Local cNaturez  := Space(10)
    Local cXNUMATR  := Space(20)
    Local cXREFER   := Space(20)
    Local cXCODRAZ  := Space(1)
    Local cXTPSAP   := Space(3)
    Local cHist     := Space(80)

    Local cEPrefix    := ""
    Local cENum       := ""
    Local cETipo      := ""
    Local cENaturz    := ""
    Local cEATR       := ""
    Local cERefer     := ""
    Local cECodRaz    := ""
    Local cESAP       := ""
    Local cEHist      := ""

    Local cVenc     := ""

    Local aPergs2   := {}

    Local cQuery    := ""

    Local nX        := 0

    Default nSaldo  := 0

    If nSaldo <> 0

        If nSaldo < 0
            nSaldo  := nSaldo * -1 
        EndIf 

            aAdd(aPergs2, {1, "Prefixo",        cPrefix,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Numero",         cNumero,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Tipo",           cTipo,      "",".T.","05",".T." , 80,.T.})
			aAdd(aPergs2, {1, "Natureza",       cNaturez,    "",".T.","SED",".T.", 80,.T.}) //E1_NATUREZ 10
			aAdd(aPergs2, {1, "Num atrib",      cXNUMATR,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Referencia",     cXREFER,    "",".T.","",".T."   , 80,.T.})
			aAdd(aPergs2, {1, "Razใo Esp.",     cXCODRAZ,   "",".T.","ZZU",".T.", 80,.T.})
			aAdd(aPergs2, {1, "Tip Doc CAOA",   cXTPSAP,    "",".T.","ZE8",".T.", 80,.T.})
			aAdd(aPergs2, {1, "Historico",      cHist,      "",".T.","",".T."   , 80,.T.})

			//Se a pergunta for confirma, chama a tela
			If ParamBox(aPergs2, "Cliente: "+ cComCli +" Valor: "+ Alltrim(Str(nSaldo)))

				cNumero := GetNum(MV_PAR01,MV_PAR02, MV_PAR03)

                cEPrefix    := MV_PAR01
                cENum       := MV_PAR02
                cETipo      := MV_PAR03
                cENaturz    := MV_PAR04
                cEATR       := MV_PAR05
                cERefer     := MV_PAR06
                cECodRaz    := MV_PAR07
                cESAP       := MV_PAR08
                cEHist      := MV_PAR09

                nDac ++

                cVenc := DtoS(DataValida(Date(),.T.))

				RecLock(cTab2,.T.)   
					(cTab2)->OK         :=  oMark2:Mark()
					(cTab2)->E1_PREFIXO := MV_PAR01
					(cTab2)->E1_NUM     := cNumero
					(cTab2)->E1_XNUMATR := MV_PAR05
					(cTab2)->E1_XREFER  := MV_PAR06
					(cTab2)->E1_XCODRAZ := MV_PAR07
					(cTab2)->E1_XTPSAP  := MV_PAR08
					(cTab2)->E1_HIST    := AllTrim(MV_PAR09)
					(cTab2)->E1_TIPO    := MV_PAR03
					(cTab2)->E1_NATUREZ := MV_PAR04
					(cTab2)->E1_PARCELA := ""
					(cTab2)->E1_CLIENTE := cComCli  
					(cTab2)->E1_LOJA    := cComLoj 
					(cTab2)->E1_EMISSAO := Date()
					(cTab2)->E1_VENCTO  := StoD(cVenc)
					(cTab2)->E1_VENCREA := StoD(cVenc)
					(cTab2)->E1_VALOR   := nSaldo
					(cTab2)->E1_SALDO   := nSaldo
					(cTab2)->REC        := 0
					(cTab2)->DAC        := nDac
				(cTab2)->(MsUnLock())

            (cA1)->(DbGoTop())

            While  (cA1)->(!Eof())

                BFin070((cA1)->REC)
                aAdd(aBNcc,(cA1)->REC)

                (cA1)->(DbSkip())
            EndDo

            (cA2)->(DbGoTop())
            
            While  (cA2)->(!Eof())

                BFin070((cA2)->REC)
                aAdd(aBNF,(cA2)->REC)

                (cA2)->(DbSkip())
            EndDo
 
            If Inc040(nDac,cEPrefix,cNumero,"",DtoS(Date()),cVenc,cVenc,nSaldo,cComCli,cComLoj,cETipo,cENaturz,cEHist,cESAP,cECodRaz,cERefer,cEATR)

                cQuery := " UPDATE "+ o1TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aBNcc)

                    If nX < Len(aBNcc)
                        cQuery += AllTrim(Str(aBNcc[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aBNcc[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery)

                cQuery := " UPDATE "+ o2TempTable:GetRealName()
                cQuery += " SET OK = '',STATUS = '3' "
                cQuery += " WHERE REC in ("

                For nX := 1 to Len(aBNF)

                    If nX < Len(aBNF)
                        cQuery += AllTrim(Str(aBNF[nX])) + ", "
                    Else 
                        cQuery += AllTrim(Str(aBNF[nX]))
                    EndIf  

                Next nX 

                cQuery += ")"

                TCSqlExec(cQuery)

                TCSqlExec("UPDATE " + o2TempTable:GetRealName() + " SET OK = '',STATUS = '3' WHERE DAC = "+ AllTrim(Str(nDac)) +" "  ) 

                MsgAlert("Processo concluํdo com sucesso","Aten็ใo")

            Else 

                lErro      := .T.

                Alert("Erro de processamento! O processo serแ revertido")

                For nX:= 1 to Len(aBNcc)

                    If EstNcc(aBNcc[nX])
                    
                    Else 
                        Alert("Erro no estorno, favor acionar o time de TI")
                        exit
                    EndIf

                Next nX 

            EndIf 
        EndIf 

    Else
        lRet := .F.
        Alert("Saldo zero, processo abortado")
    EndIf 

    oMark1:Refresh(.T.)
    oMark2:Refresh(.T.)

Return lRet
