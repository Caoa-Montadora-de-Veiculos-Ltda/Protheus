#INCLUDE "TOTVS.CH"


/*
    - ETAPA 1
    - Ponto de Entrada para manipular filtro inicial da geração do bordero
    - Ponto de entrada utilizado para identificação dos modelos (Manual e Automatico) do bordero.
    - RECRIAR A TELA PADRAO DO INICIO DA INCLUSAO DO BORDERO
    - Documentacao: https://tdn.totvs.com/pages/releaseview.action?pageId=6071420

    PCCRFO - 18/09/2026 - Melhorias na validação dos campos da Tela e nos botoes [Ok] e [Cancelar]
*/

USER FUNCTION F240GAVE()
    
    //aDados[2] := STOD("20250201")
    //aDados[5] := "CX1"
    //aDados[6] := "0001"
    //aDados[7] := "0000000001"
    //aDados[11] := "01"  /* MODELO */
    //aDados[12] := "10"  /* FORMAPAG */
    //aDados[13] := nOpc  /* OPC - 1 PASSA | OPC - 0 NAO PASSA */

    Local aDados    As Array    
    Local lOk       As Logical
    Local oDlgPerg  As Object

    aDados := PARAMIXB

    If !(lOk := IsBlind())

        //Reset no Tipo/Modelo de pagamento
        PARAMIXB[11] := Space(2)
        PARAMIXB[12] := Space(2)

        DEFINE MSDIALOG oDlgPerg FROM 05,10 TO 120,255 TITLE "Tipo Bordero de Pagamentos " PIXEL

            @ 005,010 TO 050,115 LABEL "Selecione o Tipo de Bordero " OF oDlgPerg PIXEL
            TButton():New( 025, 020, "Automatico", oDlgPerg,    {|| oDlgPerg:End(),lOk:=fMontaTela(1)},035,011, ,,,.T.,,,,,,)
            TButton():New( 025, 070, "Manual"    , oDlgPerg,    {|| oDlgPerg:End(),lOk:=fMontaTela(2)},035,011, ,,,.T.,,,,,,)

        ACTIVATE MSDIALOG oDlgPerg CENTER
    
    EndIf

    aDados[13] := IIf(lOk,1,0) 

Return (aDados)


Static Function fMontaTela(nTipo)

    Local oDlgBor
    Local cSubConta := Space(20)
    Local aOpcStat  := {"01 REAL","02 DOLAR","03 Euro","05 IENE"}
    Local lOk       := .F.

    ///Inserido por Rodrigo Salomão 14/10/2025 ///INICIO///
    Private dDtBor  := CToD("")
    Private cRef2   := Space(TamSX3('E2_XREFER2')[01])
    ///Inserido por Rodrigo Salomão 14/10/2025 ///FINAL///

    //Validacao Janela para selecionar tipo de bordero (Somente em novos borderos | em caso de cancelamento nao apresente a tela.)
    DEFINE MSDIALOG oDlgBor FROM 05,10 TO 340,400 TITLE " Bordero de Pagamentos " PIXEL
 
        @ 005,005 TO 035,190 LABEL "" OF oDlgBor PIXEL
        @ 010,008 SAY oTit01 PROMPT "Numero "       SIZE 030, 020 OF oDlgBor PIXEL
        @ 017,008 MSGET oVar01 VAR cNumBor          SIZE 030, 011 PIXEL OF oDlgBor WHEN .F. Picture "@!"
        @ 010,043 SAY oTit02 PROMPT "Vencto de "    SIZE 030, 020 OF oDlgBor PIXEL
        @ 017,043 MSGET oVar02 VAR PARAMIXB[2]      SIZE 045, 011 PIXEL OF oDlgBor WHEN .T. Picture "@D"    
        @ 010,093 SAY oTit03 PROMPT "Ate "          SIZE 030, 020 OF oDlgBor PIXEL
        @ 017,093 MSGET oVar03 VAR PARAMIXB[3]      SIZE 045, 011 PIXEL OF oDlgBor WHEN .T. Picture "@D"    
        @ 010,143 SAY oTit04 PROMPT "Limite Valor " SIZE 030, 020 OF oDlgBor PIXEL
        @ 017,143 MSGET oVar04 VAR PARAMIXB[4]      SIZE 045, 011 PIXEL OF oDlgBor WHEN .T. Picture "@E 999.99"    
        
        @ 045,005 TO 097,190 LABEL "" OF oDlgBor PIXEL
        @ 050,008 SAY oTit05 PROMPT "Banco "        SIZE 030, 020 OF oDlgBor PIXEL
        @ 057,008 MSGET oVar05 VAR PARAMIXB[5]      SIZE 020, 011 PIXEL OF oDlgBor F3 "SA6" WHEN .T. Picture "@!"
        @ 050,043 SAY oTit06 PROMPT "Agencia "      SIZE 030, 020 OF oDlgBor PIXEL
        @ 057,043 MSGET oVar06 VAR PARAMIXB[6]      SIZE 030, 011 PIXEL OF oDlgBor WHEN .T. Picture "@!"
        @ 050,083 SAY oTit07 PROMPT "Conta "        SIZE 030, 020 OF oDlgBor PIXEL
        @ 057,083 MSGET oVar07 VAR PARAMIXB[7]      SIZE 050, 011 PIXEL OF oDlgBor WHEN .T. Picture "@!"
        @ 050,138 SAY oTit08 PROMPT "Sub Conta "    SIZE 030, 020 OF oDlgBor PIXEL
        @ 057,138 MSGET oVar08 VAR cSubConta        SIZE 040, 011 PIXEL OF oDlgBor WHEN .T. Picture "@!"          
        @ 072,008 SAY oTit09 PROMPT "Contrato "     SIZE 030, 020 OF oDlgBor PIXEL
        @ 079,008 MSGET oVar09 VAR PARAMIXB[8]      SIZE 040, 011 PIXEL OF oDlgBor WHEN .T. Picture "@!"

        ///Inserido por Rodrigo Salomão 16/09/2025 ///INICIO///          
        @ 072,055 SAY oTit09 PROMPT "Ref. CAOA 2" SIZE 040, 020 OF oDlgBor PIXEL
        @ 079,055 MSGET oVar09 VAR   cRef2        SIZE 130, 011 PIXEL OF oDlgBor WHEN .T. 
        ///Inserido por Rodrigo Salomão 16/09/2025 ///FINAL///
        
        @ 107,005 TO 137,190 LABEL "" OF oDlgBor PIXEL
        @ 113,008 SAY oTit10 PROMPT "Moeda "        SIZE 030, 020 OF oDlgBor PIXEL
        //@ 120,008 MSGET oVar10 VAR PARAMIXB[10]     SIZE 045, 011 PIXEL OF oDlgBor WHEN .T. Picture "@E 9"        
        @ 122, 008 MSCOMBOBOX oComboBo1 VAR PARAMIXB[9] ITEMS aOpcStat SIZE 040, 012 OF oDlgBor WHEN .T. COLORS 0, 16777215 PIXEL
        @ 113,058 SAY oTit11 PROMPT "Modelo "       SIZE 030, 020 OF oDlgBor PIXEL
        @ 120,058 MSGET oVar11 VAR PARAMIXB[11]     SIZE 030, 011 PIXEL OF oDlgBor F3 "58" WHEN IF(nTipo=1,.F.,.T.) VALID() Picture "@!"
        @ 113,093 SAY oTit12 PROMPT "Tipo Pagto "   SIZE 030, 020 OF oDlgBor PIXEL
        @ 120,093 MSGET oVar12 VAR PARAMIXB[12]     SIZE 030, 011 PIXEL OF oDlgBor F3 "59" WHEN IF(nTipo=1,.F.,.T.) Picture "@!"

        ///Inserido por Rodrigo Salomão 16/09/2025 ///INICIO///          
        @ 113,128 SAY oTit09 PROMPT "Data Pagto."   SIZE 050, 020 OF oDlgBor PIXEL
        @ 120,128 MSGET oVar09 VAR   dDtBor         SIZE 040, 011 PIXEL OF oDlgBor WHEN .T. Picture "@D" 
        ///Inserido por Rodrigo Salomão 16/09/2025 ///FINAL///

        TButton():New( 143, 115, "Ok"      , oDlgBor,   {|| lOk:=.T.,fExecBor(1,oDlgBor,nTipo)} ,030,011,,,,.T.,,,,,,)
        TButton():New( 143, 150, "Cancelar", oDlgBor,   {|| lOk:=.F.,fExecBor(0,oDlgBor,nTipo)} ,030,011,,,,.T.,,,,,,)

    ACTIVATE MSDIALOG oDlgBor CENTER

    If lOk
        U_F0102004(dDtBor,cRef2) //<== Salva Dados Inserido por Rodrigo Salomão 14/10/2025 
    EndIf

Return lOk


Static Function fExecBor(nOpc,oDlgBor,nTipo)

    Local cMsgErr   := ""

    If nOpc = 1

        If Empty(PARAMIXB[5]) .Or. Empty(PARAMIXB[6]) .Or. Empty(PARAMIXB[7])
           cMsgErr := "Selecione algum Banco/Agencia/Conta."

        ElseIf nTipo = 2 .And. Empty(PARAMIXB[11])
            cMsgErr := "Selecione algum Modelo de Pagamento."

        ElseIf nTipo = 2 .And. Empty(PARAMIXB[12])
            cMsgErr := "Selecione algum Tipo de Pagamento."

        ElseIf nTipo = 2 .And. AllTrim(PARAMIXB[11]) <> "00"
            cMsgErr := "Modelo de Pagamento nao permitida para Bordero Manual."

        ElseIf nTipo = 2 .And. AllTrim(PARAMIXB[12]) <> "00"
            cMsgErr := "Tipo de Pagamento nao permitida para Bordero Manual."

        ElseIf Empty(dDtBor)         //Inserido por Rodrigo Salomão 13/10/2025
            cMsgErr := "A Data do Pagamento não pode estar em branco."

        ElseIf (dDtBor < dDataBase)  //Inserido por Rodrigo Salomão 13/10/2025
            cMsgErr := "A Data do Pagamento não pode ser menor que a data atual."

        EndIf
    
    EndIf

    If Empty(cMsgErr)

        PutMV("MV_ZTIPBOR",IIf(nTipo=1,"A","M"))
        oDlgBor:End()

    Else
        MsgInfo(cMsgErr,"Bordero de Pagamentos")

    EndIf

Return
