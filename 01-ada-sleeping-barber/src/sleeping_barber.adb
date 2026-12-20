with Ada.Command_Line; use Ada.Command_Line;
with Ada.Containers.Doubly_Linked_Lists;
with Ada.Numerics.Float_Random;
with Ada.Strings.Wide_Unbounded; use Ada.Strings.Wide_Unbounded;
with Ada.Wide_Text_IO; use Ada.Wide_Text_IO;

procedure Sleeping_Barber is
   package Random renames Ada.Numerics.Float_Random;
   package Clients is new Ada.Containers.Doubly_Linked_Lists (Positive);
   package Messages is new Ada.Containers.Doubly_Linked_Lists
     (Unbounded_Wide_String);

   --  У неотрицательного числа Wide_Image начинается с пробела.
   function Img (N : Natural) return Wide_String is (N'Wide_Image);

   procedure Simulate (Seats, Total, Haircut_Ms : Natural) is
      Haircut : constant Duration := Duration (Haircut_Ms) / 1_000;

      protected Shop is
         procedure Arrive (Id : Positive);
         entry Get_Cldient (Id : out Natural);
         procedure Finish;
         entry Read_Log (Line : out Unbounded_Wide_String);
         function Summary return Wide_String;
      private
         Chair   : Natural := 0;  --  Ноль означает свободное рабочее кресло.
         Waiting : Clients.List;
         Closed  : Boolean := Total = 0;  --  Новых клиентов больше не будет.
         Served  : Natural := 0;
         Left    : Natural := 0;
         Log     : Messages.List;
         procedure Record_Event (Text : Wide_String);
      end Shop;

      protected body Shop is
         procedure Record_Event (Text : Wide_String) is
         begin
            Log.Append (To_Unbounded_Wide_String (Text));
         end Record_Event;

         procedure Arrive (Id : Positive) is
            Name : constant Wide_String := "Клиент" & Img (Id);
         begin
            Record_Event (Name & " пришёл");
            if Chair = 0 then
               Chair := Id;
               Record_Event ("Парикмахер проснулся");
            elsif Natural (Waiting.Length) < Seats then
               Waiting.Append (Id);
               Record_Event (Name & " ждёт (занято" & Img (Natural (Waiting.Length))
                             & " из" & Img (Seats) & ")");
            else
               Left := Left + 1;
               Record_Event (Name & " ушёл: нет мест");
            end if;
            Closed := Id = Total;
         end Arrive;

         --  Пока кресло свободно, парикмахер спит без опроса очереди.
         entry Get_Cldient (Id : out Natural) when Chair /= 0 or Closed is
         begin
            Id := Chair;
            if Id /= 0 then
               Record_Event ("Парикмахер стрижёт клиента" & Img (Id));
            end if;
         end Get_Cldient;

         procedure Finish is
         begin
            Served := Served + 1;
            Record_Event ("Парикмахер закончил стрижку клиента" & Img (Chair));
            if Waiting.Is_Empty then
               Chair := 0;
               if not Closed then
                  Record_Event ("Парикмахер уснул");
               end if;
            else
               --  Сразу резервируем кресло за первым в очереди.
               Chair := Waiting.First_Element;
               Waiting.Delete_First;
            end if;
         end Finish;

         --  Вывод выполняет основная задача за пределами защищённого объекта.
         entry Read_Log (Line : out Unbounded_Wide_String)
           when not Log.Is_Empty or (Closed and Chair = 0)
         is
         begin
            if Log.Is_Empty then
               Line := Null_Unbounded_Wide_String;
            else
               Line := Log.First_Element;
               Log.Delete_First;
            end if;
         end Read_Log;

         function Summary return Wide_String is
         begin
            pragma Assert (Served + Left = Total and Waiting.Is_Empty);
            return "Обслужено:" & Img (Served) & ", ушло:" & Img (Left)
              & ", всего:" & Img (Total);
         end Summary;
      end Shop;

      task Barber;
      task Arrivals;

      task body Barber is
         Id : Natural;
      begin
         loop
            Shop.Get_Cldient (Id);
            exit when Id = 0;
            delay Haircut;
            Shop.Finish;
         end loop;
      end Barber;

      task body Arrivals is
         Generator : Random.Generator;
      begin
         Random.Reset (Generator);
         for Id in 1 .. Total loop
            delay Duration (0.25 * Random.Random (Generator));
            Shop.Arrive (Id);
         end loop;
      end Arrivals;

      Line : Unbounded_Wide_String;
   begin
      if Total > 0 then
         Put_Line ("Парикмахер уснул");
      end if;
      loop
         Shop.Read_Log (Line);
         exit when Length (Line) = 0;
         Put_Line (To_Wide_String (Line));
      end loop;
      Put_Line (Shop.Summary);
   end Simulate;

   procedure Usage is
   begin
      Put_Line (Standard_Error,
                "Запуск: sleeping_barber <мест> <клиентов> <время стрижки, мс>");
      Put_Line (Standard_Error, "Укажите три целых неотрицательных числа.");
      Set_Exit_Status (Failure);
   end Usage;

   Seats, Total, Haircut_Ms : Natural;
begin
   if Argument_Count /= 3 then
      Usage;
      return;
   end if;
   begin
      Seats      := Natural'Value (Argument (1));
      Total      := Natural'Value (Argument (2));
      Haircut_Ms := Natural'Value (Argument (3));
   exception
      when Constraint_Error =>
         Usage;
         return;
   end;
   Simulate (Seats, Total, Haircut_Ms);
end Sleeping_Barber;
